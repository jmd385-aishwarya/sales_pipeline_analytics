CREATE PROCEDURE [datamart].[sp_dim_calendar]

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
        DROP TABLE if Exists [datamart].[temp_calendar]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        *
        
    INTO [datamart].[temp_calendar]
    FROM [ssot].[calendar]
    ;

    BEGIN TRY
        DROP TABLE if Exists [datamart].[dim_calendar]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
    * INTO [datamart].[dim_calendar]
    FROM [datamart].[temp_calendar]

    DROP TABLE [datamart].[temp_calendar]
    ;

END;
GO

