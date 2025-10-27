CREATE PROCEDURE [ssot].[sp_pipeline_stage_history]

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
        DROP TABLE if Exists [ssot].[temp_pipeline_stage_history]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[temp_missing_stages]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[temp_remove_regression]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    -- /* The stored procedure retrieves relevant fields required for the stage History with each stage only one record data for our calculation */
    WITH

    calc_days_in_stage AS (

        SELECT
            opportunity_key
            , sales_rep_key
            , account_key
            , CASE
                WHEN LOWER(actual_pipeline_stage) = 'upside qualified' THEN 'Upside'
                ELSE actual_pipeline_stage
            END                                                             AS pipeline_stage
            , is_closed
            , is_closed_won
            , opportunity_close_date
            , estimated_close_date
            , opportunity_start_date
            , tcv_or_est_margin
            , CAST(last_modified_date AS datetime2)                         AS last_modified_date

        FROM [ssot].opportunity
        WHERE
            is_deleted = 'FALSE'
            AND missing_active_tcv_or_est_margin = 0
    )

    , pipeline_stage_order AS (

        SELECT 
            Pipeline_Stage                          AS pipeline_stage
            , CAST(pipeline_stage_order AS INT)     AS stage_order

        FROM [ssot].[stage_mapping]
        WHERE Pipeline_Stage NOT IN ('Won', 'Lost')

    )

    , stage_history AS (

        SELECT
            opportunity_key
            , sales_rep_key
            , account_key
            , pipeline_stage
            , MAX(is_closed)                        AS is_closed
            , MAX(is_closed_won)                    AS is_closed_won
            , MAX(opportunity_close_date)           AS opportunity_close_date
            , MAX(estimated_close_date)             AS estimated_close_date
            , MAX(opportunity_start_date)           AS opportunity_start_date
            , MAX(tcv_or_est_margin)                AS tcv_or_est_margin
            , MIN(last_modified_date)               AS last_modified_date

        FROM calc_days_in_stage
        GROUP BY
            opportunity_key
            , sales_rep_key
            , account_key
            , pipeline_stage
    )

    , fill_blank AS (

        SELECT
            opportunity_key
            , sales_rep_key
            , account_key
            , CASE WHEN pipeline_stage IS NULL
                THEN LEAD(pipeline_stage) OVER (PARTITION BY opportunity_key ORDER BY last_modified_date)
                ELSE pipeline_stage
            END AS pipeline_stage
            , is_closed
            , is_closed_won
            , opportunity_close_date
            , estimated_close_date
            , opportunity_start_date
            , tcv_or_est_margin
            , last_modified_date

        FROM stage_history
    )

    , dedupe AS (

        SELECT
            opportunity_key
            , sales_rep_key
            , account_key
            , pipeline_stage
            , MAX(is_closed)                            AS is_closed
            , MAX(is_closed_won)                        AS is_closed_won
            , MAX(opportunity_close_date)               AS opportunity_close_date
            , MAX(estimated_close_date)                 AS estimated_close_date
            , MAX(opportunity_start_date)               AS opportunity_start_date
            , MAX(tcv_or_est_margin)                    AS tcv_or_est_margin
            , MIN(last_modified_date)                   AS last_modified_date

        FROM fill_blank
        GROUP BY
            opportunity_key
            , sales_rep_key
            , account_key
            , pipeline_stage

    )

    , prep AS (

        SELECT
            *
            , last_modified_date AS valid_from
            , LEAD(last_modified_date)OVER(PARTITION BY opportunity_key ORDER BY last_modified_date) AS valid_to

        FROM dedupe

    )

    , final AS (

        SELECT
            opportunity_key
            , sales_rep_key
            , account_key
            , p.pipeline_stage
            , s.stage_order                                 AS pipeline_stage_order
            , is_closed
            , is_closed_won
            , opportunity_close_date
            , estimated_close_date
            , opportunity_start_date
            , tcv_or_est_margin
            , last_modified_date
            , p.valid_from                                  AS stage_entered_date
            , CASE
                WHEN p.is_closed = 1 THEN COALESCE(p.opportunity_close_date, p.estimated_close_date)
                ELSE COALESCE(p.valid_to, GETUTCDATE())
            END                                             AS stage_left_date
            , ca.working_days                               AS days_in_stage

        FROM prep AS p
        LEFT JOIN pipeline_stage_order AS s
            ON p.pipeline_stage = s.pipeline_stage

        CROSS APPLY (
            SELECT
            /* count only working days between the two dates */
                COUNT(*) AS working_days
            FROM [ssot].[calendar] dc
            WHERE dc.date >= p.valid_from
            AND dc.date <=
                CASE
                    WHEN p.is_closed = 1 THEN COALESCE(p.opportunity_close_date, p.estimated_close_date)
                    ELSE COALESCE(p.valid_to, GETUTCDATE())
                END
            AND dc.is_weekday    = 1
            AND dc.is_holiday_uk = 0
        ) AS ca
    )

    SELECT
        *
    INTO [ssot].[temp_pipeline_stage_history]
    FROM final
    ;

    WITH
    -- Materialized stage orders with indexes-friendly structure
    all_stage_orders AS (

            SELECT 'IT' AS stage_type, 'Pipeline' AS pipeline_stage, 1 AS pipeline_stage_order
            UNION ALL SELECT 'IT', 'Upside', 2
            UNION ALL SELECT 'IT', 'Forecast', 3
            UNION ALL SELECT 'NON_IT', 'Diarised Meeting', 1
            UNION ALL SELECT 'NON_IT', 'Gathering Information', 2
            UNION ALL SELECT 'NON_IT', 'Pending Presentation', 3
            UNION ALL SELECT 'NON_IT', 'Waiting Decision', 4
            UNION ALL SELECT 'NON_IT', 'Approval', 5

    )

    -- Single pass through existing data to get all required metrics
    , existing_with_meta AS (

        SELECT
            e.*
            -- Classify opportunity type in single pass
            , CASE
                WHEN e.pipeline_stage IN ('Pipeline', 'Upside', 'Forecast') THEN 'IT'
                ELSE 'NON_IT'
            END AS stage_type
            -- Get max closed and overall max stage per opportunity using window functions
            , MAX(CASE WHEN e.is_closed = 1 THEN e.pipeline_stage_order ELSE NULL END)
                OVER (PARTITION BY e.opportunity_key) AS max_closed_stage_opp
            , MAX(e.pipeline_stage_order)
                OVER (PARTITION BY e.opportunity_key) AS max_overall_stage_opp
            -- Get min stage order for fallback logic
            , MIN(e.pipeline_stage_order)
                OVER (PARTITION BY e.opportunity_key) AS min_stage_opp
            , MIN(e.last_modified_date)
                OVER (PARTITION BY e.opportunity_key) AS earliest_date_opp

        FROM [ssot].[temp_pipeline_stage_history] e

    )

    -- Optimized opportunity metadata - single record per opportunity
    , opportunity_summary AS (

        SELECT DISTINCT
            opportunity_key
            , stage_type
            , COALESCE(max_closed_stage_opp, max_overall_stage_opp) AS max_stage
            , min_stage_opp
            , earliest_date_opp

        FROM existing_with_meta
    )

    -- Get additional required fields from existing records for missing stages
    , missing_stages_with_context AS (

        SELECT
            os.opportunity_key
            , aso.pipeline_stage
            , aso.pipeline_stage_order
            , os.max_stage
            , os.min_stage_opp
            , os.earliest_date_opp
            -- Get the most recent record before this stage for inheritance,
            -- fallback to any record if no prior stage exists
            , COALESCE(
                    (SELECT TOP 1 e.sales_rep_key
                FROM existing_with_meta e
                WHERE e.opportunity_key = os.opportunity_key
                AND e.pipeline_stage_order < aso.pipeline_stage_order
                ORDER BY e.pipeline_stage_order DESC),
                (SELECT TOP 1 e.sales_rep_key
                FROM existing_with_meta e
                WHERE e.opportunity_key = os.opportunity_key
                ORDER BY e.pipeline_stage_order ASC)
            )                                                   AS sales_rep_key

            , COALESCE(
                    (SELECT TOP 1 e.account_key
                FROM existing_with_meta e
                WHERE e.opportunity_key = os.opportunity_key
                AND e.pipeline_stage_order < aso.pipeline_stage_order
                ORDER BY e.pipeline_stage_order DESC),
                (SELECT TOP 1 e.account_key
                FROM existing_with_meta e
                WHERE e.opportunity_key = os.opportunity_key
                ORDER BY e.pipeline_stage_order ASC)
            )                                                   AS account_key

            , COALESCE(
                    (SELECT TOP 1 e.opportunity_close_date
                FROM existing_with_meta e
                WHERE e.opportunity_key = os.opportunity_key
                AND e.pipeline_stage_order < aso.pipeline_stage_order
                ORDER BY e.pipeline_stage_order DESC),
                (SELECT TOP 1 e.opportunity_close_date
                FROM existing_with_meta e
                WHERE e.opportunity_key = os.opportunity_key
                ORDER BY e.pipeline_stage_order ASC)
            )                                                   AS opportunity_close_date

            , COALESCE(
                    (SELECT TOP 1 e.estimated_close_date
                FROM existing_with_meta e
                WHERE e.opportunity_key = os.opportunity_key
                AND e.pipeline_stage_order < aso.pipeline_stage_order
                ORDER BY e.pipeline_stage_order DESC),
                (SELECT TOP 1 e.estimated_close_date
                FROM existing_with_meta e
                WHERE e.opportunity_key = os.opportunity_key
                ORDER BY e.pipeline_stage_order ASC)
            )                                                   AS estimated_close_date

            , COALESCE(
                    (SELECT TOP 1 e.opportunity_start_date
                FROM existing_with_meta e
                WHERE e.opportunity_key = os.opportunity_key
                AND e.pipeline_stage_order < aso.pipeline_stage_order
                ORDER BY e.pipeline_stage_order DESC),
                (SELECT TOP 1 e.opportunity_start_date
                FROM existing_with_meta e
                WHERE e.opportunity_key = os.opportunity_key
                ORDER BY e.pipeline_stage_order ASC)
            )                                                   AS opportunity_start_date

            , COALESCE(
                    (SELECT TOP 1 e.tcv_or_est_margin
                FROM existing_with_meta e
                WHERE e.opportunity_key = os.opportunity_key
                AND e.pipeline_stage_order < aso.pipeline_stage_order
                ORDER BY e.pipeline_stage_order DESC),
                (SELECT TOP 1 e.tcv_or_est_margin
                FROM existing_with_meta e
                WHERE e.opportunity_key = os.opportunity_key
                ORDER BY e.pipeline_stage_order ASC)
            )                                                   AS tcv_or_est_margin

            -- For dates and status, keep the original logic since these are more stage-specific
            , (SELECT TOP 1 e.last_modified_date
            FROM existing_with_meta e
            WHERE e.opportunity_key = os.opportunity_key
            AND e.pipeline_stage_order < aso.pipeline_stage_order
            ORDER BY e.pipeline_stage_order DESC)               AS prior_date
            
            , (SELECT TOP 1 e.is_closed
            FROM existing_with_meta e
            WHERE e.opportunity_key = os.opportunity_key
            AND e.pipeline_stage_order < aso.pipeline_stage_order
            ORDER BY e.pipeline_stage_order DESC)               AS prior_is_closed
            , (SELECT TOP 1 e.is_closed_won
            FROM existing_with_meta e
            WHERE e.opportunity_key = os.opportunity_key
            AND e.pipeline_stage_order < aso.pipeline_stage_order
            ORDER BY e.pipeline_stage_order DESC)               AS prior_is_closed_won

        FROM opportunity_summary os
        JOIN all_stage_orders aso
            ON os.stage_type = aso.stage_type
            AND aso.pipeline_stage_order <= os.max_stage
        WHERE NOT EXISTS (
                SELECT 1
            FROM existing_with_meta e
            WHERE e.opportunity_key = os.opportunity_key
            AND e.pipeline_stage_order = aso.pipeline_stage_order
        )

    )

    -- Calculate stage entry/exit dates and days for missing stages
    , missing_stages_calculated AS (

        SELECT
            m.opportunity_key
            , COALESCE(m.sales_rep_key,
                    (SELECT TOP 1 sales_rep_key FROM existing_with_meta e2
                    WHERE e2.opportunity_key = m.opportunity_key ORDER BY pipeline_stage_order))    AS sales_rep_key
            , COALESCE(m.account_key,
                    (SELECT TOP 1 account_key FROM existing_with_meta e2
                    WHERE e2.opportunity_key = m.opportunity_key ORDER BY pipeline_stage_order))    AS account_key
            , m.pipeline_stage
            , m.pipeline_stage_order
            , COALESCE(m.prior_is_closed, 0)                                                        AS is_closed
            , COALESCE(m.prior_is_closed_won, 0)                                                    AS is_closed_won
            , m.opportunity_close_date
            , m.estimated_close_date
            , m.opportunity_start_date
            , m.tcv_or_est_margin
            , COALESCE(m.prior_date, m.earliest_date_opp)                                           AS last_modified_date
            , COALESCE(m.prior_date, m.earliest_date_opp)                                           AS stage_entered_date

            -- Calculate stage_left_date based on next stage or current logic
            , COALESCE(
                    (SELECT TOP 1 e.stage_entered_date
                FROM existing_with_meta e
                WHERE e.opportunity_key = m.opportunity_key
                AND e.pipeline_stage_order > m.pipeline_stage_order
                ORDER BY e.pipeline_stage_order ASC),
                CASE
                    WHEN COALESCE(m.prior_is_closed, 0) = 1 THEN COALESCE(m.opportunity_close_date, m.estimated_close_date)
                    ELSE GETUTCDATE()
                END
            )                                                                                       AS stage_left_date

        FROM missing_stages_with_context m

    )

    -- Calculate working days for missing stages
    , missing_stages_final AS (

        SELECT
            m.*
            , ca.working_days AS days_in_stage

        FROM missing_stages_calculated m
        CROSS APPLY (
                SELECT
                COUNT(*) AS working_days
            FROM [ssot].[calendar] dc
            WHERE dc.date >= m.stage_entered_date
            AND dc.date <= m.stage_left_date
            AND dc.is_weekday = 1
            AND dc.is_holiday_uk = 0
        ) AS ca

    )

    -- Final union with all columns
    , final AS (

            -- Missing stages with calculated values
        SELECT
            opportunity_key
            , sales_rep_key
            , account_key
            , pipeline_stage
            , pipeline_stage_order
            , is_closed
            , is_closed_won
            , opportunity_close_date
            , estimated_close_date
            , opportunity_start_date
            , tcv_or_est_margin
            , last_modified_date
            , stage_entered_date
            , stage_left_date
            , days_in_stage

        FROM missing_stages_final

        UNION ALL
        
        -- Existing stages
        SELECT
            opportunity_key
            , sales_rep_key
            , account_key
            , pipeline_stage
            , pipeline_stage_order
            , is_closed
            , is_closed_won
            , opportunity_close_date
            , estimated_close_date
            , opportunity_start_date
            , tcv_or_est_margin
            , last_modified_date
            , stage_entered_date
            , stage_left_date
            , days_in_stage

        FROM [ssot].[temp_pipeline_stage_history]
    )

    SELECT
        opportunity_key
        , sales_rep_key
        , account_key
        , pipeline_stage
        , pipeline_stage_order
        , is_closed
        , is_closed_won
        , opportunity_close_date
        , estimated_close_date
        , opportunity_start_date
        , tcv_or_est_margin
        , last_modified_date
        , stage_entered_date
        , stage_left_date
        , days_in_stage

    INTO [ssot].[temp_missing_stages]
    FROM final;

    WITH
    -- Add row numbers and identify regressions
    stages_with_sequence AS (

        SELECT
            *
            , ROW_NUMBER() OVER (PARTITION BY opportunity_key ORDER BY pipeline_stage_order, stage_entered_date)                    AS stage_sequence
            , LEAD(pipeline_stage_order) OVER (PARTITION BY opportunity_key ORDER BY pipeline_stage_order, stage_entered_date)      AS next_stage_order
            , LEAD(stage_entered_date) OVER (PARTITION BY opportunity_key ORDER BY pipeline_stage_order, stage_entered_date)        AS next_stage_entered_date
            , LEAD(is_closed) OVER (PARTITION BY opportunity_key ORDER BY pipeline_stage_order, stage_entered_date)                 AS next_is_closed
            , LEAD(is_closed_won) OVER (PARTITION BY opportunity_key ORDER BY pipeline_stage_order, stage_entered_date)             AS next_is_closed_won
            , LEAD(last_modified_date) OVER (PARTITION BY opportunity_key ORDER BY pipeline_stage_order, stage_entered_date)        AS next_last_modified_date

        FROM [ssot].[temp_missing_stages]

    )

    -- Identify regression patterns and their outcomes
    , regression_analysis AS (

        SELECT
            *
            , CASE
                WHEN next_stage_order < pipeline_stage_order THEN 1
                ELSE 0
            END AS is_regression
            -- For each stage, find the ultimate outcome after any regressions
            , MAX(is_closed) OVER (
                    PARTITION BY opportunity_key
                ORDER BY stage_entered_date
            ) AS ultimate_is_closed
            , MAX(is_closed_won) OVER (
                    PARTITION BY opportunity_key
                ORDER BY stage_entered_date
            ) AS ultimate_is_closed_won
            , MAX(last_modified_date) OVER (
                    PARTITION BY opportunity_key
                ORDER BY stage_entered_date
            ) AS ultimate_last_modified_date
            , ROW_NUMBER() OVER (PARTITION BY opportunity_key ORDER BY pipeline_stage_order DESC,stage_entered_date DESC) AS reverse_order

        FROM stages_with_sequence

    )

    -- Process regressions and consolidate stages
    , processed_stages AS (

        SELECT
            opportunity_key
            , sales_rep_key
            , account_key
            , pipeline_stage
            , pipeline_stage_order
            , opportunity_close_date
            , estimated_close_date
            , opportunity_start_date
            , tcv_or_est_margin
            , stage_entered_date

            -- Only mark ultimate stage as closed
            , CASE
                WHEN reverse_order = 1 THEN ultimate_is_closed
                ELSE 0
            END                                                                         AS is_closed

            , CASE
                WHEN reverse_order = 1 THEN ultimate_is_closed_won
                ELSE 0
            END                                                                         AS is_closed_won

            , last_modified_date

            -- For non-ultimate stages: stage_left_date = next stage's entry date
            -- For ultimate stage: closure date or current date
            , CASE
                WHEN reverse_order = 1 THEN
                    CASE
                        WHEN ultimate_is_closed = 1 THEN COALESCE(opportunity_close_date, estimated_close_date)
                        ELSE GETUTCDATE()
                    END
                ELSE
                    COALESCE(next_stage_entered_date, GETUTCDATE())
            END                                                                         AS stage_left_date

        FROM regression_analysis
    )

    -- Recalculate days_in_stage for all records
    , final_processed_stages AS (
        
        SELECT
            p.*
            , ca.working_days AS days_in_stage

        FROM processed_stages p
        CROSS APPLY (
                SELECT
                COUNT(*) AS working_days
            FROM [ssot].[calendar] dc
            WHERE dc.date >= p.stage_entered_date
            AND dc.date <= p.stage_left_date
            AND dc.is_weekday = 1
            AND dc.is_holiday_uk = 0
        ) AS ca
    )

    SELECT
        *
    INTO [ssot].[temp_remove_regression]
    FROM final_processed_stages
    ;



    BEGIN TRY
        DROP TABLE if Exists [ssot].[pipeline_stage_history]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        *
    INTO [ssot].[pipeline_stage_history]
    FROM [ssot].[temp_remove_regression]
    ;

    DROP TABLE IF EXISTS [ssot].[temp_pipeline_stage_history];

    DROP TABLE IF EXISTS [ssot].[temp_missing_stages];

    DROP TABLE IF EXISTS [ssot].[temp_remove_regression];

END;
GO

