CREATE PROCEDURE [ssot].[sp_sales_pipeline]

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
        DROP TABLE if Exists [ssot].[temp_sales_pipeline]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    WITH
    base_pipeline_data AS (

        SELECT
            o.opportunity_key
            , o.refreshed_at
            , o.is_closed
            , o.is_closed_won
            , o.is_active
            , o.is_deleted
            , o.missing_active_tcv_or_est_margin
            , o.opportunity_close_date                              AS close_date
            , o.opportunity_start_date                              AS contract_start_date
            , o.estimated_close_date
            , CASE
                WHEN LOWER(o.state_code) <> 'open'
                    THEN COALESCE(o.opportunity_close_date, o.estimated_close_date)
                ELSE COALESCE(o.estimated_close_date ,o.opportunity_close_date)
            END                                                     AS contract_end_date
            , CAST(o.last_modified_date AS DATE)                    AS last_stage_change_date
            , CAST(o.opportunity_created_at AS DATE)                AS opportunity_created_date
            , o.opportunity_name
            , o.opportunity_type
            , o.lead_source
            , o.business_unit
            , o.chance_of_closing                                   AS probability
            , o.close_reason                                        AS win_loss_reason
            , o.state_code
            , o.valid_from
            , o.valid_to
            , o.opportunity_duration_in_days
            , o.currency
            , o.forecast_category
            , o.sales_rep_key
            , o.sme_key
            , o.lead_key
            , o.account_key
            , o.opp_hist_key
            , o.telemarketer_key
            , o.amount                                              AS deal_amount
            , o.net_tcv
            , o.net_margin
            , o.actual_margin
            , o.estimated_margin
            , o.software_margin
            , o.hardware_margin
            , o.tcv
            , o.mrr
            , o.estimated_amount
            , o.tcv_remaining
            , o.tcv_or_est_margin
            , o.sme_rate
        FROM [ssot].[opportunity] o

    )

    , calculated_dimensions AS (
                -- Add calculated dimensions
        SELECT
            base.*
            -- Calc days since last activity & stage change
            , DATEDIFF(DAY, base.last_stage_change_date, GETUTCDATE())      AS days_since_last_stage_change
            -- Calculating opportunity sales cycle days (closed only)
            , CASE
                WHEN base.is_closed = 1
                    THEN DATEDIFF(DAY, base.opportunity_created_date, base.close_date)
            END                                                             AS sales_cycle_days
            -- -- Checking if close date is in the past
            , CASE
                WHEN base.is_closed = 1
                    AND base.close_date < GETUTCDATE()
                    THEN 1
                ELSE 0
            END                                                             AS is_close_date_in_past

        FROM base_pipeline_data AS base
    )

    , final AS (

        SELECT
            opportunity_key
            , sales_rep_key
            , sme_key
            , telemarketer_key
            , lead_key
            , account_key
            , opp_hist_key
            , deal_amount
            , is_closed
            , is_closed_won
            , is_active
            , is_deleted
            , missing_active_tcv_or_est_margin
            , close_date
            , contract_start_date
            , contract_end_date
            , last_stage_change_date
            , estimated_close_date
            , opportunity_created_date
            , opportunity_name
            , opportunity_type
            , lead_source
            , business_unit
            , probability
            , win_loss_reason
            , currency
            , forecast_category
            , days_since_last_stage_change
            , sales_cycle_days
            , is_close_date_in_past
            , net_tcv
            , net_margin
            , actual_margin
            , estimated_margin
            , software_margin
            , hardware_margin
            , tcv
            , mrr
            , estimated_amount
            , tcv_remaining
            , tcv_or_est_margin
            , sme_rate
            , state_code
            , valid_from
            , valid_to
            , opportunity_duration_in_days
            , refreshed_at
        FROM calculated_dimensions

    )
    
    SELECT
        *
    INTO [ssot].[temp_sales_pipeline]
    FROM final
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[sales_pipeline]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
    * INTO [ssot].[sales_pipeline]
    FROM [ssot].[temp_sales_pipeline]
    ;

    DROP TABLE [ssot].[temp_sales_pipeline]
    ;

END;
GO

