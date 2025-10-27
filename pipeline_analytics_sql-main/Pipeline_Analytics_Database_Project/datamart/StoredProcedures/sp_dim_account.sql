CREATE PROCEDURE [datamart].[sp_dim_account]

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
        DROP TABLE if Exists [datamart].[temp_account]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    WITH acc_dim AS (

        SELECT
            account_id
            , COALESCE(account_name,'Blank')                        AS account_name
            , COALESCE(account_type,'Blank')                        AS account_type
            , sales_rep_id
            , COALESCE(account_city,'Blank')                        AS account_city
            , COALESCE(account_country,'Blank')                     AS account_country
            , COALESCE(industry_code,0)                             AS industry_code
            , account_source
            , COALESCE(state_code, 'Blank')                         AS state_code
            , company_registration_no
            , number_of_employees
            , account_key
            , sales_rep_key
            , CAST(refreshed_at AS DATETIME2)                       AS refreshed_at

        FROM [ssot].[account]
    )

    , final AS (

        SELECT
            CASE WHEN o.account_id IS NULL AND t.[Value] IS NOT NULL
                THEN CONVERT(UNIQUEIDENTIFIER,STUFF(STUFF(STUFF(STUFF(t.target_key,9,0,'-'),14,0,'-'),19,0,'-'),24,0,'-'))
                ELSE o.account_id
            END AS account_id
            , CASE WHEN o.account_name IS NULL AND t.[Value] IS NOT NULL
                THEN 'SALES TARGET'
                ELSE o.account_name
            END AS account_name
            , CASE WHEN o.account_type IS NULL AND t.[Value] IS NOT NULL
                THEN 'Blank'
                ELSE o.account_type
            END AS account_type
            , CASE WHEN o.sales_rep_id IS NULL AND t.[Value] IS NOT NULL
                THEN CONVERT(UNIQUEIDENTIFIER,STUFF(STUFF(STUFF(STUFF(t.user_key,9,0,'-'),14,0,'-'),19,0,'-'),24,0,'-'))
                ELSE o.sales_rep_id
            END AS sales_rep_id
            , CASE WHEN o.account_city IS NULL AND t.[Value] IS NOT NULL
                THEN 'Blank'
                ELSE o.account_city
            END AS account_city
            , CASE WHEN o.account_country IS NULL AND t.[Value] IS NOT NULL
                THEN 'Blank'
                ELSE o.account_country
            END AS account_country
            , CASE WHEN o.industry_code IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.industry_code
            END AS industry_code
            , CASE WHEN o.account_source IS NULL AND t.[Value] IS NOT NULL
                THEN NULL
                ELSE o.account_source
            END AS account_source
            , CASE WHEN o.state_code IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.state_code
            END AS state_code
            , CASE WHEN o.company_registration_no IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.company_registration_no
            END AS company_registration_no
            , CASE WHEN o.number_of_employees IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.number_of_employees
            END AS number_of_employees
            , CASE WHEN o.account_key IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_key
                ELSE o.account_key
            END AS account_key
            , COALESCE(o.sales_rep_key, t.user_key) AS sales_rep_key
            , CASE WHEN o.refreshed_at IS NULL AND t.[Value] IS NOT NULL
                THEN '1900-01-01'
                ELSE o.refreshed_at
            END AS refreshed_at
            , ROW_NUMBER() OVER (PARTITION BY
                CASE WHEN o.account_key IS NULL AND t.[Value] IS NOT NULL
                    THEN t.target_key
                    ELSE o.account_key
                END
                ORDER BY
                CASE WHEN o.refreshed_at IS NULL AND t.[Value] IS NOT NULL
                THEN '1900-01-01'
                ELSE o.refreshed_at
                END
            ) AS rn

        FROM acc_dim o
        FULL JOIN ssot.[target] AS t
            ON o.sales_rep_key = t.user_key AND t.user_key IS NOT NULL
    )
    
    SELECT
        *
    INTO [datamart].[temp_account]
    FROM final
    WHERE rn = 1
    ;

    BEGIN TRY
        DROP TABLE if Exists [datamart].[dim_account]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        * 
    INTO [datamart].[dim_account]
    FROM [datamart].[temp_account]
    ;

    DROP TABLE [datamart].[temp_account];

END;
GO

