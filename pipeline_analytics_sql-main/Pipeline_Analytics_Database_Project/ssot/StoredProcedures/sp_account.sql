CREATE PROCEDURE [ssot].[sp_account]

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
        DROP TABLE if Exists [ssot].[temp_account]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    WITH
    
    latest_records AS (

        SELECT
            *
            , ROW_NUMBER()OVER(PARTITION BY accountid ORDER BY loaded_at DESC)  AS rank_order

        FROM [raw].[account]

    )

    , latest_types AS (

        SELECT
            *
            , ROW_NUMBER()OVER(PARTITION BY new_accounttypeid ORDER BY loaded_at DESC)  AS rank_order

        FROM [raw].[account_type]

    )

    , account_details AS (
        
        SELECT
            accountid                                                                       AS account_id
            , name                                                                          AS account_name
            , t.new_name                                                                    AS account_type
            , ownerid                                                                       AS sales_rep_id
            , address1_city                                                                 AS account_city
            , address1_country                                                              AS account_country
            , industrycode                                                                  AS industry_code
            , new_source                                                                    AS account_source
            , statecode                                                                     AS state_code
            , CAST(crfe8_companyregistrationno AS INT)                                      AS company_registration_no
            , CAST(numberofemployees AS INT)                                                AS number_of_employees
            , CONVERT(VARCHAR(32), HASHBYTES('MD5', CAST(accountid AS NVARCHAR(MAX))), 2)   AS account_key
            , CONVERT(VARCHAR(32), HASHBYTES('MD5', CAST(ownerid AS NVARCHAR(MAX))), 2)     AS sales_rep_key
            , r.loaded_at                                                                   AS refreshed_at

        FROM latest_records r
        LEFT JOIN latest_types t
            ON t.new_accounttypeid = r.new_accounttype
            AND t.rank_order = 1
        WHERE r.rank_order = 1

    )

    SELECT 
        *
    INTO [ssot].[temp_account]
    FROM account_details
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[account]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        * 
    INTO [ssot].[account]
    FROM [ssot].[temp_account]
    ;

    DROP TABLE [ssot].[temp_account]
    ;

END;
GO

