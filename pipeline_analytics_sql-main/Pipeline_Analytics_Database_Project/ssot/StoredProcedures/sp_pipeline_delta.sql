CREATE PROCEDURE [ssot].[sp_pipeline_delta]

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
        DROP TABLE if Exists [ssot].[temp_pipeline_delta]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    -- /* Calculate deltas based on flags for bridge */

    WITH

    calc_deltas AS (

        SELECT
            *
            -- New pipeline
            , CASE
                WHEN flag_new_pipeline = 1 THEN amount
                ELSE 0
            END                                       AS amt_delta_new_pipeline

            -- Closed won
            -- Note: this is negative value (left the pipeline) for the bridge to balance
            -- Note: the latest amount gets closed, any increase/decrease in amount in period before close is recorded in relevant bucket
            , CASE
                WHEN flag_closed_won = 1 THEN -amount
                ELSE 0
            END                                       AS amt_delta_closed_won

            -- Closed lost
            -- Note: this is negative value (left the pipeline) for the bridge to balance
            -- Note: the latest amount gets closed, any increase/decrease in amount in period before close is recorded in relevant bucket
            , CASE
                WHEN flag_closed_lost = 1 THEN -amount
                ELSE 0
            END                                       AS amt_delta_closed_lost

            -- Increase
            , CASE
                WHEN flag_amt_inc = 1 THEN delta_amt
                ELSE 0
            END                                       AS amt_delta_increase

            -- Decrease
            , CASE
                WHEN flag_amt_dec = 1 THEN delta_amt
                ELSE 0
            END                                       AS amt_delta_decrease

            -- BoP
            , CASE
                WHEN prev_is_closed = 0 THEN prev_amount
                ELSE 0
            END                                       AS amt_bop

            -- EoP
            , CASE
                WHEN is_closed = 0 THEN amount
                ELSE 0
            END                                       AS amt_eop

        FROM[ssot].[pipeline_lifecycle]
    )


    -- Drop dimensions not required
    , final AS(

        SELECT
            opportunity_key
            , account_key
            , sales_rep_key
            , close_date
            , prev_close_date
            , CAST(refreshed_at AS DATETIME2)                   AS refreshed_at
            , period_start
            , period_end
            , type
            , CAST(amt_bop AS DECIMAL(19,4))                    AS bop
            , CAST(amt_delta_new_pipeline AS DECIMAL(19,4))     AS new_pipeline
            , CAST(amt_delta_increase AS DECIMAL(19,4))         AS increase
            , CAST(amt_delta_decrease AS DECIMAL(19,4))         AS decrease
            , CAST(amt_delta_closed_won AS DECIMAL(19,4))       AS closed_won
            , CAST(amt_delta_closed_lost AS DECIMAL(19,4))      AS closed_lost
            , CAST(amt_eop AS DECIMAL(19,4))                    AS eop

        FROM calc_deltas
        WHERE
            ROUND(amt_bop, 0) <> 0
            OR ROUND(amt_delta_new_pipeline, 0) <> 0
            OR ROUND(amt_delta_increase, 0) <> 0
            OR ROUND(amt_delta_decrease, 0) <> 0
            OR ROUND(amt_delta_closed_won, 0) <> 0
            OR ROUND(amt_delta_closed_lost, 0) <> 0
            OR ROUND(amt_eop, 0) <> 0
    )

    SELECT
        *
    INTO [ssot].[temp_pipeline_delta]
    FROM final;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[pipeline_delta]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        * 
    INTO [ssot].[pipeline_delta]
    FROM [ssot].[temp_pipeline_delta]
    ;

    DROP TABLE [ssot].[temp_pipeline_delta]
    ;

END;
GO

