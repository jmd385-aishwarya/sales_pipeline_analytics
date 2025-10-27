CREATE PROCEDURE [datamart].[sp_dim_opportunity]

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
        DROP TABLE if Exists [datamart].[temp_opportunity]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    WITH opp_dim AS (

        SELECT
            o.opp_hist_key
            , o.opportunity_key
            , o.lead_key
            , o.account_key
            , o.sales_rep_key
            , o.sme_key
            , CAST(o.opportunity_id AS nvarchar(36))                                AS opportunity_id
            , CAST(o.lead_id AS nvarchar(36))                                       AS lead_id
            , CAST(o.account_id AS nvarchar(36))                                    AS account_id
            , CAST(o.sale_rep_id AS nvarchar(36))                                   AS sale_rep_id
            , CAST(o.sme_id AS nvarchar(36))                                        AS sme_id
            , COALESCE(o.opportunity_name,'Blank')                                  AS opportunity_name
            , COALESCE(o.opportunity_number, '0')                                   AS opportunity_number
            , COALESCE(o.opportunity_type,'Blank')                                  AS opportunity_type
            , o.opportunity_created_at
            , o.estimated_close_date
            , o.opportunity_close_date
            , COALESCE(o.close_reason,'Blank')                                      AS close_reason
            , COALESCE(o.state_code,'Blank')                                        AS state_code
            , COALESCE(o.active_stage,'Blank')                                      AS active_stage
            , COALESCE(o.forecast_category,'Blank')                                 AS forecast_category
            , COALESCE(o.pipeline_stage,'Blank')                                    AS pipeline_stage
            , COALESCE(o.business_unit, 'Blank')                                    AS business_unit
            , COALESCE(o.sales_type,'Blank')                                        AS sales_type
            , CASE
                WHEN LOWER(o.state_code) = 'won'
                    THEN 'Won'
                WHEN UPPER(o.business_unit) <> 'IT'
                    THEN COALESCE(o.deal_type,'Blank')
                ELSE CASE
                    WHEN LOWER(a.account_type) = 'prospect'
                        THEN 'New Business'
                    WHEN LOWER(a.account_type) = 'client' AND LOWER(o.lead_source) <> 'renewable'
                        THEN 'Account Spend'
                    WHEN LOWER(a.account_type) = 'client' AND LOWER(o.lead_source) = 'renewable'
                        THEN 'Renewable'
                    ELSE COALESCE(o.deal_type,'Blank')
                END
            END                                                                     AS deal_type
            , COALESCE(o.lead_source,'Blank')                                       AS lead_source
            , CASE
                WHEN LOWER(o.lead_source) = 'blank' OR o.lead_source IS NULL THEN 'Others'
                ELSE COALESCE(o.lead_category,'Others')
            END AS lead_category
            , COALESCE(lead_tier,0)                                                 AS lead_tier
            , o.sme_rate
            , o.valid_from
            , o.last_modified_date
            , o.valid_to
            , o.is_active
            , o.is_closed
            , o.is_closed_won
            , o.opportunity_start_date
            , o.opportunity_duration_in_days
            , CASE
                WHEN LOWER(o.state_code) <> 'open'
                    THEN COALESCE(o.opportunity_close_date, o.estimated_close_date)
                ELSE COALESCE(o.estimated_close_date ,o.opportunity_close_date)
            END AS contract_end_date
            , CAST(o.refreshed_at AS DATETIME2)                                     AS refreshed_at

        FROM [ssot].[opportunity] o
        LEFT JOIN [ssot].account a ON o.account_key = a.account_key
        WHERE is_active = 1
        AND missing_active_tcv_or_est_margin = 0
        AND is_deleted = 'FALSE'

    )

    , final AS (

        SELECT
            CASE WHEN o.opportunity_key IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_key
                ELSE o.opportunity_key
            END AS opportunity_key
            , COALESCE(o.sales_rep_key, t.user_key) AS sales_rep_key
            , COALESCE(o.sme_key, t.user_key) AS sme_key
            , CASE WHEN o.lead_key IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_key
                ELSE o.lead_key
            END AS lead_key
            , CASE WHEN o.account_key IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_key
                ELSE o.account_key
            END AS account_key
            , CASE WHEN o.opp_hist_key IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_key
                ELSE o.opp_hist_key
            END AS opp_hist_key

            , CASE WHEN o.opportunity_id IS NULL AND t.[Value] IS NOT NULL
                THEN CONVERT(UNIQUEIDENTIFIER,STUFF(STUFF(STUFF(STUFF(t.target_key,9,0,'-'),14,0,'-'),19,0,'-'),24,0,'-'))
                ELSE o.opportunity_id
            END AS opportunity_id
            , CASE WHEN o.lead_id IS NULL AND t.[Value] IS NOT NULL
                THEN CONVERT(UNIQUEIDENTIFIER,STUFF(STUFF(STUFF(STUFF(t.target_key,9,0,'-'),14,0,'-'),19,0,'-'),24,0,'-'))
                ELSE o.lead_id
            END AS lead_id
            , CASE WHEN o.account_id IS NULL AND t.[Value] IS NOT NULL
                THEN CONVERT(UNIQUEIDENTIFIER,STUFF(STUFF(STUFF(STUFF(t.target_key,9,0,'-'),14,0,'-'),19,0,'-'),24,0,'-'))
                ELSE o.account_id
            END AS account_id
            , CASE WHEN o.sale_rep_id IS NULL AND t.[Value] IS NOT NULL
                THEN CONVERT(UNIQUEIDENTIFIER,STUFF(STUFF(STUFF(STUFF(t.user_key,9,0,'-'),14,0,'-'),19,0,'-'),24,0,'-'))
                ELSE o.sale_rep_id
            END AS sale_rep_id
            , CASE WHEN o.sme_id IS NULL AND t.[Value] IS NOT NULL
                THEN CONVERT(UNIQUEIDENTIFIER,STUFF(STUFF(STUFF(STUFF(t.user_key,9,0,'-'),14,0,'-'),19,0,'-'),24,0,'-'))
                ELSE o.sme_id
            END AS sme_id

            , CASE WHEN o.opportunity_name IS NULL AND t.[Value] IS NOT NULL
                THEN 'SALES_TARGET'
                ELSE o.opportunity_name
            END AS opportunity_name
            , CASE WHEN o.opportunity_type IS NULL AND t.[Value] IS NOT NULL
                THEN 'Blank'
                ELSE o.opportunity_type
            END AS opportunity_type
            , CASE WHEN o.opportunity_number IS NULL AND t.[Value] IS NOT NULL
                THEN '0'
                ELSE o.opportunity_number
            END AS opportunity_number

            , CASE WHEN o.opportunity_created_at IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_start_date
                ELSE o.opportunity_created_at
            END AS opportunity_created_at
            , CASE WHEN o.estimated_close_date IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_end_date
                ELSE o.estimated_close_date
            END AS estimated_close_date
            , CASE WHEN o.opportunity_close_date IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_end_date
                ELSE o.opportunity_close_date
            END AS opportunity_close_date
            , CASE WHEN o.contract_end_date IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_start_date
                ELSE o.contract_end_date
            END AS contract_end_date
            , CASE WHEN o.close_reason IS NULL AND t.[Value] IS NOT NULL
                THEN 'SALES TARGET'
                ELSE o.close_reason
            END AS close_reason
            , CASE WHEN o.state_code IS NULL AND t.[Value] IS NOT NULL
                THEN 'Open'
                ELSE o.state_code
            END AS state_code
            , CASE WHEN o.active_stage IS NULL AND t.[Value] IS NOT NULL
                THEN 'Blank'
                ELSE o.active_stage
            END AS active_stage
            , CASE WHEN o.forecast_category IS NULL AND t.[Value] IS NOT NULL
                THEN 'Blank'
                ELSE o.forecast_category
            END AS forecast_category
            , CASE WHEN o.pipeline_stage IS NULL AND t.[Value] IS NOT NULL
                THEN 'Blank'
                ELSE o.pipeline_stage
            END AS pipeline_stage
            , CASE WHEN o.business_unit IS NULL AND t.[Value] IS NOT NULL
                THEN t.Business_Unit
                ELSE o.business_unit
            END AS business_unit
            , CASE WHEN o.sales_type IS NULL AND t.[Value] IS NOT NULL
                THEN 'Blank'
                ELSE o.sales_type
            END AS sales_type
            , CASE WHEN o.deal_type IS NULL AND t.[Value] IS NOT NULL
                THEN 'Blank'
                ELSE o.deal_type
            END AS deal_type
            , CASE WHEN o.lead_source IS NULL AND t.[Value] IS NOT NULL
                THEN 'Blank'
                ELSE o.lead_source
            END AS lead_source
            , CASE WHEN o.lead_category IS NULL AND t.[Value] IS NOT NULL
                THEN 'Others'
                ELSE o.lead_category
            END AS lead_category
            , CASE WHEN o.lead_tier IS NULL AND t.[Value] IS NOT NULL
                THEN '0'
                ELSE o.lead_tier
            END AS lead_tier
            , CASE WHEN o.valid_from IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_start_date
                ELSE o.valid_from
            END AS valid_from
            , CASE WHEN o.last_modified_date IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_end_date
                ELSE o.last_modified_date
            END AS last_modified_date
            , CASE WHEN o.valid_to IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_end_date
                ELSE o.valid_to
            END AS valid_to
            , CASE WHEN o.sme_rate IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.sme_rate
            END AS sme_rate
            , CASE WHEN o.is_active IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.is_active
            END AS is_active
            , CASE WHEN o.is_closed IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.is_closed
            END AS is_closed
            , CASE WHEN o.is_closed_won IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.is_closed_won
            END AS is_closed_won
            , CASE WHEN o.opportunity_start_date IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_start_date
                ELSE o.opportunity_start_date
            END AS opportunity_start_date
            , CASE WHEN o.opportunity_duration_in_days IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.opportunity_duration_in_days
            END AS opportunity_duration_in_days
            , CASE WHEN o.refreshed_at IS NULL AND t.[Value] IS NOT NULL
                THEN '1900-01-01'
                ELSE o.refreshed_at
            END AS refreshed_at
            , ROW_NUMBER() OVER (PARTITION BY
            CASE WHEN o.opportunity_key IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_key
                ELSE o.opportunity_key
            END
            ORDER BY
            CASE WHEN o.estimated_close_date IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_end_date
                ELSE o.estimated_close_date
            END) AS rn

        FROM opp_dim o
        FULL JOIN ssot.[target] AS t
            ON EOMONTH(CAST(o.contract_end_date AS DATE)) = t.target_end_date
            AND o.sales_rep_key = t.user_key AND t.user_key IS NOT NULL
            AND o.business_unit = t.Business_Unit
    )

    SELECT
        *
    INTO [datamart].[temp_opportunity]
    FROM final
    WHERE rn = 1
    ;

    BEGIN TRY
        DROP TABLE if Exists [datamart].[dim_opportunity]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        * 
    INTO [datamart].[dim_opportunity]
    FROM [datamart].[temp_opportunity]
    ;

    DROP TABLE [datamart].[temp_opportunity];

    -- Step 1: Add column 'opp_url' if it does not already exist
    IF COL_LENGTH('datamart.dim_opportunity', 'opp_url') IS NULL
    BEGIN
        ALTER TABLE [datamart].[dim_opportunity]
        ADD opp_url NVARCHAR(MAX);
    END
    ;

    -- Step 2: Update the column with the URL
    UPDATE [datamart].[dim_opportunity]
    SET opp_url = CONCAT(
            'https://app.hubspot.com/main.aspx?appid=ac3a1806-62c6-e711-a872-002248005d25&pagetype=entityrecord&etn=opportunity&id=',
        opportunity_id
    )
    ;

END;
GO

