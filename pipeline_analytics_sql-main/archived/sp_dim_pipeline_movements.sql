SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE   PROCEDURE [dbo].[sp_fact_pipeline_conversion]
AS
BEGIN

    DROP TABLE IF EXISTS [gold].[fact_pipeline_movements];


    WITH
        base AS (
            SELECT
               *
            FROM [silver].[unified_pipeline_history]
        )

        -- Calendar table - suggest move this to another data model in silver layer
        -- Note month period used here but would also want to choose weeks or quarters, or other time period
        ,RECURSIVE calendar_table AS (
            SELECT
                DATE_TRUNC('month', CURRENT_DATE) - INTERVAL '2 years' AS period_start
            UNION ALL
            SELECT
                period_start + INTERVAL '1 month'
            FROM
                calendar_table
            WHERE
                period_start + INTERVAL '1 month' <= DATE_TRUNC('month', CURRENT_DATE)
        )
        SELECT
            period_start,
            CASE
            -- Note for the latest month, the current date is used as the period end date rather than the month end date
                WHEN period_start = DATE_TRUNC('month', CURRENT_DATE) THEN CURRENT_DATE
                ELSE period_start + INTERVAL '1 month' - INTERVAL '1 day'
            END AS period_end
        FROM
            calendar_table


        -- Cross-join SCD2 with calendar table to create snapshot table for each period
        ,snapshot_table AS (
            SELECT
                ,c.period_start
                ,c.period_end
                ,b.*
                ,CASE
                    WHEN close_date >= period_start AND close_date <= period_end THEN True
                    ELSE False
                AS is_in_eop
            FROM
                calendar_table c
            CROSS JOIN
                base b
            WHERE
                b.valid_from <= c.period_end
                AND (b.valid_to IS NULL OR b.valid_to >= c.period_start)
        )


        -- Calculate amounts & status for each opportunity in previous snapshots. Coalesce with False for relevant flags to make later flag logic simpler
        ,calc_lags AS (
            SELECT
                *
                ,COALESCE(LAG(is_in_eop) OVER(PARTITION BY opportunity_line_id ORDER BY period_start), False)       AS is_in_bop
                ,COALESCE(LAG(amount) OVER(PARTITION BY opportunity_line_id ORDER BY period_start), 0)              AS prev_amount
                ,COALESCE(LAG(is_closed) OVER(PARTITION BY opportunity_line_id ORDER BY period_start), False)       AS prev_is_closed
                ,COALESCE(LAG(is_closed_won) OVER(PARTITION BY opportunity_line_id ORDER BY period_start), False)   AS prev_is_closed_won
                ,LAG(close_date) OVER(PARTITION BY opportunity_line_id ORDER BY period_start)                       AS prev_close_date
                ,CASE
                    WHEN LAG(opportunity_line_id) OVER(PARTITION BY opportunity_line_id ORDER BY period_start) IS NULL THEN False
                    ELSE True
                END AS exists_in_prev_period
            FROM snapshot_table
        )

        ,calc_delta_amount AS (
            SELECT
                *
                ,amount - prev_amount AS delta_amount
            FROM calc_lags
            -- Filter only for opportunities present in BoP or EoP to limit dataset (those which do not appear in either are not relevant)
            WHERE is_in_bop = True OR is_in_eop = True

        )

        -- Calc delta flags for buckets
        -- Note unlike a snowball this bridge can flag into multiple buckets e.g. increased and won
        ,calc_flags AS (
            SELECT
                *
                -- New pipeline
                ,CASE
                    WHEN exists_in_prev_period = False THEN True
                    ELSE False
                END AS flag_new_pipeline

                -- Closed won
                ,CASE
                    WHEN prev_is_closed_won = False AND is_closed_won = True THEN True
                    ELSE False
                END AS flag_closed_won

                -- Closed lost
                ,CASE
                    WHEN prev_is_closed = False AND is_closed_won = False AND is_closed = True THEN True
                    ELSE False
                END AS flag_closed_lost

                -- Pushed out of period (was due to close in period, now not due to close in period)
                ,CASE
                    WHEN is_in_bop = True AND is_in_eop = False THEN True
                    ELSE False
                END AS flag_pushed_out

                -- Pulled in to period (was not due to close in period, now due to close in period)
                ,CASE
                    WHEN is_in_eop = True AND is_in_bop = False THEN True
                    ELSE False
                END AS flag_pulled_in

                -- Increased
                -- Note: must be in BoP pipeline to count as increased / decreased
                ,CASE
                    WHEN amount > prev_amount AND is_in_bop = True THEN True
                    ELSE False
                END AS flag_increased

                -- Decreased
                -- Note: must be in BoP pipeline to count as increased / decreased
                , CASE
                    WHEN amount < prev_amount AND is_in_bop = True THEN True
                    ELSE False
                END AS flag_decreased

            FROM calc_delta_amount

        -- Calculate deltas based on flags for bridge
        ,calc_deltas AS (
            SELECT
                *

                -- New pipeline
                ,CASE
                    WHEN flag_new_pipeline = True THEN amount
                    ELSE 0
                END AS delta_new_pipeline

                -- Closed won
                -- Note: this is negative value (left the pipeline) for the bridge to balance
                -- Note: the latest amount gets closed, any increase/decrease in amount in period before close is recorded in relevant bucket
                ,CASE
                    WHEN flag_closed_won = True THEN -amount
                    ELSE 0
                END AS delta_closed_won

                -- Closed lost
                -- Note: this is negative value (left the pipeline) for the bridge to balance
                -- Note: the latest amount gets closed, any increase/decrease in amount in period before close is recorded in relevant bucket
                ,CASE
                    WHEN flag_closed_lost = True THEN -amount
                    ELSE 0
                END AS delta_closed_lost

                -- Pushed out of period
                ,CASE
                    WHEN flag_pushed_out = True THEN -amount
                    ELSE 0
                END AS delta_pushed

                -- Pulled in to period
                -- Note: amount here is previous amount, delta into pipeline then recorded in increase/decrease
                ,CASE
                    WHEN flag_pulled_in = True THEN prev_amount
                    ELSE 0
                END AS delta_pulled

                -- Increase
                ,CASE
                    WHEN flag_increased = True THEN delta_amount
                    ELSE 0
                END AS delta_increase

                -- Decrease
                ,CASE
                    WHEN flag_decreased = True THEN delta_amount
                    ELSE 0
                END AS delta_decrease

                -- BoP
                ,CASE
                    WHEN is_in_bop = True THEN prev_amount
                    ELSE 0
                END AS bop

                -- EoP
                ,CASE
                    WHEN is_in_eop = True THEN amount
                    ELSE 0
                END AS eop
            
            FROM calc_flags
        )
    )

    -- Drop dimensions not required
    SELECT
                opportunity_line_id
                ,opportunity_id
                ,close_date
                ,prev_close_date
                ,period_start
                ,period_end
                ,bop
                ,delta_new_pipeline
                ,delta_pulled
                ,delta_increase
                ,delta_decrease
                ,delta_pushed
                ,delta_closed_won
                ,delta_closed_lost
                ,eop
    INTO 
        [gold].[fact_pipeline_movements]    
    FROM calc_deltas
END
GO
