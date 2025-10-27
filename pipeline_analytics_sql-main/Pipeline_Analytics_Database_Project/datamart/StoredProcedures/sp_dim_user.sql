CREATE PROCEDURE [datamart].[sp_dim_user]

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
        DROP TABLE if Exists [datamart].[temp_user]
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
    )

    SELECT
        *
    INTO [datamart].[temp_user]
    FROM user_table
    WHERE rank_order = 1
    ;

    BEGIN TRY
        DROP TABLE if Exists [datamart].[dim_user]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        * 
    INTO [datamart].[dim_user]
    FROM [datamart].[temp_user]
    ;

    DROP TABLE [datamart].[temp_user]
    ;

END;
GO

