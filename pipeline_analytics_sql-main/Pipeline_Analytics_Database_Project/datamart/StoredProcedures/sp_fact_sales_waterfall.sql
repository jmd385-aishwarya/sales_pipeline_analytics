CREATE PROCEDURE [datamart].[sp_fact_sales_waterfall]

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
        DROP TABLE if Exists [datamart].[temp_sales_waterfall]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    WITH

    source_data AS (

        SELECT
            opportunity_key
            , account_key
            , sales_rep_key
            , close_date
            , prev_close_date
            , refreshed_at
            , period_start
            , period_end
            , type
            , bop                       AS [Opening Opportunity]
            , new_pipeline              AS [Added]
            , increase                  AS [Increased]
            , decrease                  AS [Decreased]
            , closed_won                AS [Won]
            , closed_lost               AS [Lost]
            , eop                       AS [Ending Opportunity]

        FROM
                [ssot].[pipeline_delta]

    )

    , unpivot_data AS (

        SELECT
            opportunity_key
            , account_key
            , sales_rep_key
            , close_date
            , prev_close_date
            , refreshed_at
            , period_start
            , period_end
            , type
            , kpi
            , kpi_value
            , kpi_value/1000 AS th_kpi_value
            
        FROM
                source_data
        UNPIVOT
        (kpi_value FOR kpi IN (
            [Opening Opportunity]
            , [Added]
            , [Increased]
            , [Decreased]
            , [Won]
            , [Lost]
            , [Ending Opportunity]
            )
        ) AS unpvt

    )

    SELECT
        *
    INTO [datamart].[temp_sales_waterfall]
    FROM unpivot_data
    WHERE kpi_value <> 0
    ;

    BEGIN TRY
        DROP TABLE IF EXISTS [datamart].[fact_sales_waterfall]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        * 
    INTO [datamart].[fact_sales_waterfall]
    FROM [datamart].[temp_sales_waterfall]
    ;

    DROP TABLE [datamart].[temp_sales_waterfall]
    ;

END;
GO

