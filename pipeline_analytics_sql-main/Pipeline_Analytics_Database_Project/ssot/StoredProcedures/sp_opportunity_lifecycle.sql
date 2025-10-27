CREATE PROCEDURE [ssot].[sp_opportunity_lifecycle]

AS
BEGIN

    SET NOCOUNT ON; 

    IF NOT EXISTS (
        SELECT 
            1
        FROM sys.schemas
        WHERE name = N'ssot'
    )
    BEGIN
        EXEC('CREATE SCHEMA [ssot]')
    END
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[temp_pipeline_lifecycle]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    --------------
    -- Calculate amounts & status for each opportunity in previous snapshots. Coalesce with False for relevant flags to make later flag logic simpler
    --------------
    WITH

    period_data AS (

        SELECT
            period_start
            , period_end
            , opportunity_key
            , account_key
            , sales_rep_key
            , type
            , MAX(is_closed)                    AS is_closed
            , MAX(is_closed_won)                AS is_closed_won
            , MAX(amount)                       AS amount
            , MAX(close_date)                   AS close_date
            , MAX(refreshed_at)                 AS refreshed_at

        FROM [ssot].pipeline_period_snapshot
        WHERE
            opportunity_key IS NOT NULL
        GROUP BY
            period_start
            , period_end
            , opportunity_key
            , account_key
            , sales_rep_key
            , type

    )

    , calc_lags AS (

        SELECT
            *
            , COALESCE(LAG(amount) OVER(PARTITION BY opportunity_key, type ORDER BY period_start), 0)          AS prev_amount
            , COALESCE(LAG(is_closed) OVER(PARTITION BY opportunity_key, type ORDER BY period_start), 0)       AS prev_is_closed
            , COALESCE(LAG(is_closed_won) OVER(PARTITION BY opportunity_key, type ORDER BY period_start), 0)   AS prev_is_closed_won
            , LAG(close_date) OVER(PARTITION BY opportunity_key, type ORDER BY period_start)                   AS prev_close_date
            , CASE
                WHEN LAG(opportunity_key) OVER(PARTITION BY opportunity_key, type ORDER BY period_start) IS NULL THEN 0
                ELSE 1
              END                                                                                              AS exists_in_prev_period

        FROM period_data
    )

    , calc_delta_amount AS (

        SELECT
            *
            , amount - prev_amount AS delta_amt

        FROM calc_lags
    )

    -- Calc delta flags for buckets
    -- Note unlike a snowball this bridge can flag into multiple buckets e.g. increased and won
    , calc_flags AS (

        SELECT
            *
            -- New pipeline
            , CASE
                WHEN exists_in_prev_period = 0 THEN 1
                ELSE 0
            END                                               AS flag_new_pipeline

            -- Closed won
            , CASE
                WHEN prev_is_closed_won = 0 AND is_closed_won = 1 THEN 1
                ELSE 0
            END                                               AS flag_closed_won

            -- Closed lost
            , CASE
                WHEN prev_is_closed = 0 AND is_closed_won = 0 AND is_closed = 1 THEN 1
                ELSE 0
            END                                               AS flag_closed_lost

            -- Increased
            -- Note: must be in BoP pipeline to count as increased / decreased
            , CASE
                WHEN amount > prev_amount AND exists_in_prev_period = 1 THEN 1
                ELSE 0
            END                                               AS flag_amt_inc

            -- Decreased
            -- Note: must be in BoP pipeline to count as increased / decreased
            , CASE
                WHEN amount < prev_amount AND exists_in_prev_period = 1 THEN 1
                ELSE 0
            END                                               AS flag_amt_dec

        FROM calc_delta_amount
    )

    SELECT
        *
    INTO [ssot].[temp_pipeline_lifecycle]
    FROM calc_flags
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[pipeline_lifecycle]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        * 
    INTO [ssot].[pipeline_lifecycle]
    FROM [ssot].[temp_pipeline_lifecycle]
    ;

    DROP TABLE [ssot].[temp_pipeline_lifecycle]
    ;

END;
GO

