CREATE PROCEDURE [ssot].[sp_pipeline_period_snapshot]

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
        DROP TABLE if Exists [ssot].[temp_pipeline_period_snapshot]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH

    BEGIN TRY
        DROP TABLE if Exists [ssot].[temp_pipeline_period_snapshot_w]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH

    BEGIN TRY
        DROP TABLE if Exists [ssot].[temp_pipeline_period_snapshot_m]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH;

    WITH
        /* 1. Identify Non-IT, active, not-Won rows and compute cutoff_date = created_at + 2 months */
    active_status AS (

        SELECT
            opportunity_key
            , state_code
            , opportunity_created_at
            , CAST(last_modified_date AS datetime2) AS last_modified_date
            
        FROM [ssot].[opportunity] AS o
        WHERE
            o.is_active = 1
            AND o.is_deleted = 'FALSE'
            
    )

    , process_opp AS (

        SELECT
            o.opp_hist_key
            , o.opportunity_key
            , DATEADD(MONTH, 6, CAST(o.opportunity_created_at AS DATE)) AS cutoff_date
            , o.opportunity_close_date

        FROM [ssot].[opportunity] AS o
        INNER JOIN active_status AS a
            ON o.opportunity_key = a.opportunity_key
        WHERE
            a.state_code <> 'Won'
            AND o.is_active = 1
            AND o.is_deleted = 'FALSE'
            
    )

    /* 2. Construct base_stages with forced “Lost” flags */
    , base_stages AS (

        SELECT
            o.opp_hist_key
            , o.opportunity_key
            , o.account_key
                /* forced Lost logic */
            , CASE
                WHEN p.cutoff_date IS NOT NULL
                    AND CAST(o.last_modified_date AS DATE) >= p.cutoff_date
                THEN 1
                ELSE o.is_closed
            END                                                                 AS is_closed

            , CASE
                WHEN p.cutoff_date IS NOT NULL
                    AND CAST(o.last_modified_date AS DATE) >= p.cutoff_date
                THEN 0
                ELSE o.is_closed_won
            END                                                                 AS is_closed_won

            , o.tcv_or_est_margin                                                AS amount

            /* effective close_date = earlier of (cutoff_date, actual) when forced or actual otherwise */
            , CASE
                WHEN p.cutoff_date IS NOT NULL
                    AND CAST(o.last_modified_date AS DATE) >= p.cutoff_date
                    AND (
                            o.opportunity_close_date IS NULL
                        OR p.cutoff_date < o.opportunity_close_date
                        )
                THEN p.cutoff_date
                ELSE o.opportunity_close_date
            END                                                                 AS close_date

            /* override last_modified_date for forced Lost so that SCD2 picks up the change right at cutoff */
            , CASE
                WHEN p.cutoff_date IS NOT NULL
                    AND CAST(o.last_modified_date AS DATE) >= p.cutoff_date
                THEN p.cutoff_date
                ELSE o.last_modified_date
            END                                                                 AS last_modified_date

            , o.sales_rep_key
            , o.refreshed_at

            /* recompute state hash; inject “Lost” if forced, else normal state_code */
            , CONVERT(NVARCHAR(32),
                HASHBYTES(
                        'MD5',
                    CONCAT(
                            CAST(o.opportunity_id    AS NVARCHAR(MAX)),
                        CAST(o.account_id        AS NVARCHAR(MAX)),
                        CAST(o.sale_rep_id       AS NVARCHAR(MAX)),
                        CAST(
                                CASE
                                WHEN p.cutoff_date IS NOT NULL
                                    AND CAST(o.last_modified_date AS DATE) >= p.cutoff_date
                                THEN 'Lost'
                                ELSE o.state_code
                            END
                            AS NVARCHAR(MAX)
                        ),
                        CAST(o.active_stage      AS NVARCHAR(MAX)),
                        CAST(o.forecast_category AS NVARCHAR(MAX)),
                        CAST(o.tcv_or_est_margin AS NVARCHAR(MAX))
                    )
                )
            , 2
            )                                                                   AS state_unique_key

        FROM [ssot].[opportunity] AS o
        LEFT JOIN process_opp AS p
            ON o.opportunity_key = p.opportunity_key
        WHERE
            o.is_deleted = 'FALSE'
            AND (LOWER(o.close_reason) NOT LIKE 'cherry' OR close_reason IS NULL)
            AND o.is_cherry = 0
    )

    /* 3. Deduplicate by state_unique_key, assign ROW_NUMBER for SCD2 */
    , unique_base_stage AS (

        SELECT
            *
            , ROW_NUMBER() OVER (
                    PARTITION BY state_unique_key
                ORDER BY last_modified_date
            ) AS rn

        FROM base_stages
    )

    /* 4. Build valid_from / valid_to windows */
    , deduped_records AS (

        SELECT
            opportunity_key
            , account_key
            , sales_rep_key
            , is_closed
            , is_closed_won
            , amount
            , close_date
            , refreshed_at
            , CAST(last_modified_date AS DATE)                                  AS valid_from
            , CASE
                WHEN is_closed = 1 THEN
                    CAST(DATEADD(DAY, 1, last_modified_date) AS DATE)
                ELSE
                    CAST(
                            LEAD(last_modified_date)
                        OVER (PARTITION BY opportunity_key ORDER BY last_modified_date)
                        AS DATE
                    )
            END                                                                AS valid_to

        FROM unique_base_stage
        WHERE rn = 1
    )

    /* 5. Group multiple updates within the same valid window */
    , grouped AS (

        SELECT
            opportunity_key
            , account_key
            , sales_rep_key
            , is_closed
            , is_closed_won
            , valid_from
            , valid_to
            , COALESCE(MAX(amount), 0)          AS amount
            , MAX(refreshed_at)                 AS refreshed_at
            , MAX(close_date)                   AS close_date

        FROM deduped_records
        GROUP BY
            opportunity_key
            , account_key
            , sales_rep_key
            , is_closed
            , is_closed_won
            , valid_from
            , valid_to

    )

    /* 6. Gather weekly periods for last 2 years */
    , calendar_table_weekly AS (

        SELECT 
            DISTINCT
            firstday_of_week                    AS period_start
            , lastday_of_week                   AS period_end

        FROM [ssot].[calendar]
        WHERE
            firstday_of_week <= CAST(GETDATE() AS DATE)
            AND lastday_of_week >= DATEADD(YEAR, -2, CAST(GETDATE() AS DATE))
    
    )

    , last_two_year_calculation_weekly AS (

        SELECT
            period_start
            , CASE
                WHEN period_start = DATEADD(MONTH, DATEDIFF(MONTH, 0, GETDATE()), 0)
                THEN CAST(GETDATE() AS DATE)
                ELSE period_end
            END AS period_end

        FROM calendar_table_weekly
        WHERE
            period_start >= DATEADD(
                    YEAR,
                -2,
                DATEADD(MONTH, DATEDIFF(MONTH, 0, GETDATE()), 0)
            )
    ),

    /* 7. Left-join grouped opportunity windows to each weekly period */
    snapshot_table_weekly AS (

        SELECT
            c.period_start
            , c.period_end
            , b.*

        FROM last_two_year_calculation_weekly AS c
        LEFT JOIN grouped AS b
            ON (
                    b.valid_from >= c.period_start
                AND b.valid_to   <= c.period_end
            )
            OR
            (
                    b.valid_from <= c.period_end
                AND (b.valid_to IS NULL OR b.valid_to >= c.period_end)
            )

    )

    /* 8. Final shape */
    , final AS (

        SELECT
            period_start
            , period_end
            , opportunity_key
            , account_key
            , sales_rep_key
            , is_closed
            , is_closed_won
            , valid_from
            , valid_to
            , amount
            , refreshed_at
            , close_date
            , 'Weekly' AS type
            
        FROM snapshot_table_weekly
    )

    SELECT
        *
    INTO [ssot].[temp_pipeline_period_snapshot_w]
    FROM final;

    WITH
    /* 1. Identify Non-IT, active, not-Won rows and compute cutoff_date = created_at + 2 months */
    active_status AS (

        SELECT
            opportunity_key
            , state_code
            , opportunity_created_at
            , last_modified_date

        FROM [ssot].[opportunity] AS o
        WHERE
            o.is_active = 1
            AND o.is_deleted = 'FALSE'
            
    )

    , process_opp AS (

        SELECT
            o.opp_hist_key
            , o.opportunity_key
            , DATEADD(MONTH, 6, CAST(o.opportunity_created_at AS DATE)) AS cutoff_date
            , o.opportunity_close_date

        FROM [ssot].[opportunity] AS o
        INNER JOIN active_status AS a
            ON o.opportunity_key = a.opportunity_key
        WHERE
            a.state_code <> 'Won'
            AND o.is_active = 1
            AND o.is_deleted = 'FALSE'
            
    )

    /* 2. Construct base_stages with forced “Lost” flags */
    , base_stages AS (

        SELECT
            o.opp_hist_key
            , o.opportunity_key
            , o.account_key

            /* forced Lost logic */
            , CASE
                WHEN p.cutoff_date IS NOT NULL
                    AND CAST(o.last_modified_date AS DATE) >= p.cutoff_date
                THEN 1
                ELSE o.is_closed
            END                                                             AS is_closed

            , CASE
                WHEN p.cutoff_date IS NOT NULL
                    AND CAST(o.last_modified_date AS DATE) >= p.cutoff_date
                THEN 0
                ELSE o.is_closed_won
            END                                                             AS is_closed_won

            , o.tcv_or_est_margin                                           AS amount

            /* effective close_date = earlier of (cutoff_date, actual) when forced or actual otherwise */
            , CASE
                WHEN p.cutoff_date IS NOT NULL
                    AND CAST(o.last_modified_date AS DATE) >= p.cutoff_date
                    AND (
                            o.opportunity_close_date IS NULL
                        OR p.cutoff_date < o.opportunity_close_date
                        )
                THEN p.cutoff_date
                ELSE o.opportunity_close_date
            END                                                             AS close_date

            /* override last_modified_date for forced Lost so that SCD2 picks up the change right at cutoff */
            , CASE
                WHEN p.cutoff_date IS NOT NULL
                    AND CAST(o.last_modified_date AS DATE) >= p.cutoff_date
                THEN p.cutoff_date
                ELSE o.last_modified_date
            END                                                             AS last_modified_date

            , o.sales_rep_key
            , o.refreshed_at

            /* recompute state hash; inject “Lost” if forced, else normal state_code */
            , CONVERT(NVARCHAR(32),
                HASHBYTES(
                        'MD5',
                    CONCAT(
                            CAST(o.opportunity_id    AS NVARCHAR(MAX)),
                        CAST(o.account_id        AS NVARCHAR(MAX)),
                        CAST(o.sale_rep_id       AS NVARCHAR(MAX)),
                        CAST(
                                CASE
                                WHEN p.cutoff_date IS NOT NULL
                                    AND CAST(o.last_modified_date AS DATE) >= p.cutoff_date
                                THEN 'Lost'
                                ELSE o.state_code
                            END
                            AS NVARCHAR(MAX)
                        ),
                        CAST(o.active_stage      AS NVARCHAR(MAX)),
                        CAST(o.forecast_category AS NVARCHAR(MAX)),
                        CAST(o.tcv_or_est_margin AS NVARCHAR(MAX))
                    )
                )
            , 2
            )                                                               AS state_unique_key

        FROM [ssot].[opportunity] AS o
        LEFT JOIN process_opp AS p
            ON o.opportunity_key = p.opportunity_key
        WHERE
            o.is_deleted = 'FALSE'
            AND (LOWER(o.close_reason) NOT LIKE 'cherry' OR close_reason IS NULL)

    )

    /* 3. Deduplicate by state_unique_key, assign ROW_NUMBER for SCD2 */
    , unique_base_stage AS (

            SELECT
            *
            , ROW_NUMBER() OVER (
                    PARTITION BY state_unique_key
                ORDER BY last_modified_date
            ) AS rn
        FROM base_stages

    )

    /* 4. Build valid_from / valid_to windows */
    , deduped_records AS (

        SELECT
            opportunity_key
            , account_key
            , sales_rep_key
            , is_closed
            , is_closed_won
            , amount
            , close_date
            , refreshed_at
            , CAST(last_modified_date AS DATE)                                  AS valid_from
            , CASE
                WHEN is_closed = 1 THEN
                    CAST(DATEADD(DAY, 1, last_modified_date) AS DATE)
                ELSE
                    CAST(
                            LEAD(last_modified_date)
                        OVER (PARTITION BY opportunity_key ORDER BY last_modified_date)
                        AS DATE
                    )
            END                                                                 AS valid_to

        FROM unique_base_stage
        WHERE rn = 1

    )

    /* 5. Group multiple updates within the same valid window */
    , grouped AS (

        SELECT
            opportunity_key
            , account_key
            , sales_rep_key
            , is_closed
            , is_closed_won
            , valid_from
            , valid_to
            , COALESCE(MAX(amount), 0)      AS amount
            , MAX(refreshed_at)             AS refreshed_at
            , MAX(close_date)               AS close_date

        FROM deduped_records
        GROUP BY
            opportunity_key
            , account_key
            , sales_rep_key
            , is_closed
            , is_closed_won
            , valid_from
            , valid_to
    )

    /* 6. Gather monthly periods for last 2 years */
    , calendar_table_monthly AS (
        SELECT
            DISTINCT
            firstday_of_month   AS  period_start
            , lastday_of_month  AS  period_end
        FROM
            [ssot].[calendar]
        WHERE
            firstday_of_month <= CAST(GETDATE() AS DATE)  -- Include periods up to today
            AND lastday_of_month >= DATEADD(YEAR, -2, CAST(GETDATE() AS DATE)) -- Optional: Filter last 2 years
    )

    , last_two_year_calcualtion_monthly AS (
        SELECT
            period_start
            , CASE
                -- For the latest month, use CURRENT_DATE as the period_end
                WHEN period_start = DATEADD(MONTH, DATEDIFF(MONTH, 0, GETDATE()), 0) THEN CAST(GETDATE() AS DATE)
                ELSE period_end
            END AS period_end
        FROM calendar_table_monthly
        WHERE
            period_start >= DATEADD(YEAR, -2, DATEADD(MONTH, DATEDIFF(MONTH, 0, GETDATE()), 0))
    )

    /* 7. Left-join grouped opportunity windows to each monthly period */
    , snapshot_table_weekly AS (
        SELECT
            c.period_start
            , c.period_end
            , b.*
        FROM calendar_table_monthly AS c
        LEFT JOIN grouped AS b
            ON (
                    b.valid_from >= c.period_start
                AND b.valid_to   <= c.period_end
            )
            OR
            (
                    b.valid_from <= c.period_end
                AND (b.valid_to IS NULL OR b.valid_to >= c.period_end)
            )
    )

    -- LEFT-join SCD2 with calendar table to create snapshot table for each period
    , snapshot_table_monthly AS (

        SELECT
            c.period_start
            , c.period_end
            , b.*
        FROM
            last_two_year_calcualtion_monthly c
        LEFT JOIN
            grouped b
        ON
            (
                    b.valid_from >= c.period_start
                AND  b.valid_to <= c.period_end
            )
                OR
            (
                    b.valid_from <= c.period_end
                AND (b.valid_to IS NULL OR b.valid_to >= c.period_end)
            )

    )

    , final AS (

        SELECT
            period_start
            , period_end
            , opportunity_key
            , account_key
            , sales_rep_key
            , is_closed
            , is_closed_won
            , valid_from
            , valid_to
            , amount
            , refreshed_at
            , close_date
            , 'Monthly' AS type

        FROM snapshot_table_monthly
    )

    SELECT
        *
    INTO [ssot].[temp_pipeline_period_snapshot_m]
    FROM final
    ;

    /* create the snapshot of the each opportunity at each opportunity at each period end using valid from and valid to */
    WITH

    final AS (
        
        SELECT
            period_start
            , period_end
            , opportunity_key
            , account_key
            , sales_rep_key
            , is_closed
            , is_closed_won
            , valid_from
            , valid_to
            , amount
            , refreshed_at
            , close_date
            , type
        FROM [ssot].[temp_pipeline_period_snapshot_w]

        UNION ALL

        SELECT
            period_start
            , period_end
            , opportunity_key
            , account_key
            , sales_rep_key
            , is_closed
            , is_closed_won
            , valid_from
            , valid_to
            , amount
            , refreshed_at
            , close_date
            , type
        FROM [ssot].[temp_pipeline_period_snapshot_m]
    )

    SELECT
        *
    INTO [ssot].[temp_pipeline_period_snapshot]
    FROM final
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[pipeline_period_snapshot]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
    * INTO [ssot].[pipeline_period_snapshot]
    FROM [ssot].[temp_pipeline_period_snapshot]
    ;

    DROP TABLE [ssot].[temp_pipeline_period_snapshot];
    DROP TABLE [ssot].[temp_pipeline_period_snapshot_w];
    DROP TABLE [ssot].[temp_pipeline_period_snapshot_m];

END;
GO

