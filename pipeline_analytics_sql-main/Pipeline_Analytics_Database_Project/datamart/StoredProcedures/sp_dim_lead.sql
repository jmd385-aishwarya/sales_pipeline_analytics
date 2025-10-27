CREATE PROCEDURE [datamart].[sp_dim_lead]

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
        DROP TABLE if Exists [datamart].[temp_lead]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        *

    INTO [datamart].[temp_lead]
    FROM [ssot].[lead]
    ;

    BEGIN TRY
        DROP TABLE if Exists [datamart].[dim_lead]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        * 
        
    INTO [datamart].[dim_lead]
    FROM [datamart].[temp_lead]
    ;

    DROP TABLE [datamart].[temp_lead]
    ;

END;
GO

