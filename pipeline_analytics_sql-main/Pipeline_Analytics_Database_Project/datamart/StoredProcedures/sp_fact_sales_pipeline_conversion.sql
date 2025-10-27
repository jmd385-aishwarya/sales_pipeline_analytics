CREATE PROCEDURE [datamart].[sp_fact_sales_pipeline_conversion]

AS
BEGIN

    SET NOCOUNT ON; 

    IF NOT EXISTS (
        SELECT 
            1
        FROM sys.schemas
        WHERE name = N'datamart'
    )
    BEGIN
        EXEC('CREATE SCHEMA [datamart]')
    END
    ;

    BEGIN TRY
        DROP TABLE if Exists [datamart].[temp_pipeline_conversion]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    WITH opp_details AS (

        SELECT
            *
        FROM [ssot].pipeline_stage_history

    ),

    -- Assign row numbers to track change over time per opportunity and stage
    stage_ranked AS (

        SELECT
            *
            , LEAD(pipeline_stage_order) OVER(PARTITION BY opportunity_key ORDER BY pipeline_stage_order, stage_entered_date)           AS next_pipeline_stage_order
            , LEAD(is_closed) OVER(PARTITION BY opportunity_key ORDER BY pipeline_stage_order, stage_entered_date)                      AS next_is_closed
            , LEAD(is_closed_won) OVER(PARTITION BY opportunity_key ORDER BY pipeline_stage_order, stage_entered_date)                  AS next_is_closed_won
            , LAG(pipeline_stage_order) OVER(PARTITION BY opportunity_key ORDER BY pipeline_stage_order, stage_entered_date)            AS last_pipeline_stage_order

        FROM opp_details
    ),

    -- Calculate duration of each stage
    stage_duration AS (

        SELECT
            opportunity_key
            , sales_rep_key
            , account_key
            , opportunity_close_date
            , estimated_close_date
            , opportunity_start_date
            , last_modified_date
            , CAST(opportunity_start_date AS DATE)  AS period_date
            , pipeline_stage
            , pipeline_stage_order
            , CASE
                -- First check if this is the ultimate stage and it's closed/lost
                WHEN is_closed = 1 AND is_closed_won = 0
                    THEN 'Lost / disqualified'
                WHEN is_closed = 1 AND is_closed_won = 1
                    THEN 'Won'
                -- Then handle movement based on chronological progression
                WHEN next_pipeline_stage_order IS NULL
                    THEN 'Remaining in stage'
                -- Compare stage orders in chronological sequence
                WHEN next_pipeline_stage_order > pipeline_stage_order
                    THEN 'Progressed to next stage'
                WHEN next_pipeline_stage_order < pipeline_stage_order
                    THEN 'Regressed to previous stage'
                WHEN next_pipeline_stage_order = pipeline_stage_order
                    THEN 'Remaining in stage'
                ELSE 'Remaining in stage'
            END AS pipeline_stage_movement
            , days_in_stage
            , tcv_or_est_margin
            , tcv_or_est_margin/1000 AS th_tcv_or_est_margin
            
        FROM stage_ranked
    )

    SELECT
        *
    INTO [datamart].[temp_pipeline_conversion]
    FROM stage_duration
    ;

    BEGIN TRY
        DROP TABLE if Exists [datamart].[fact_pipeline_conversion]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        * 
    INTO [datamart].[fact_pipeline_conversion]
    FROM [datamart].[temp_pipeline_conversion]

    DROP TABLE [datamart].[temp_pipeline_conversion]
    ;

END;
GO

