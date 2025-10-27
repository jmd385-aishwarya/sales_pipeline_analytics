CREATE PROCEDURE [datamart].[sp_dim_telemarketer]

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
        DROP TABLE if Exists [datamart].[temp_telemarketer]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    WITH

    user_table AS (

    SELECT

        *
        , ROW_NUMBER()OVER(PARTITION BY user_id ORDER BY createdon DESC) AS rank_order

    FROM [ssot].[user]
    WHERE
        user_key IN (
            SELECT
                DISTINCT telemarketer_key
            FROM [ssot].[sales_pipeline]
        )
    )

    SELECT
        *
    INTO [datamart].[temp_telemarketer]
    FROM user_table
    WHERE rank_order = 1

    BEGIN TRY
        DROP TABLE if Exists [datamart].[dim_telemarketer]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
    * INTO [datamart].[dim_telemarketer]
    FROM [datamart].[temp_telemarketer]
    ;

    DROP TABLE [datamart].[temp_telemarketer]
    ;

END;
GO

