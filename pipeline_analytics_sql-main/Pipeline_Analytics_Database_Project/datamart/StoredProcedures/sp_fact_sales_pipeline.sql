CREATE PROCEDURE [datamart].[sp_fact_sales_pipeline]

AS
BEGIN

    SET NOCOUNT ON; 

    IF NOT EXISTS (
            SELECT 1
        FROM sys.schemas
        WHERE name = N'datamart'
    )
    BEGIN
        EXEC('CREATE SCHEMA [datamart]')
    END
    ;

    BEGIN TRY
        DROP TABLE if Exists [datamart].[temp_sales_pipeline]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    WITH opp_details AS (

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
            , close_date
            , estimated_close_date
            , contract_start_date
            , contract_end_date
            , last_stage_change_date
            , opportunity_created_date
            , probability
            , win_loss_reason
            , currency
            , days_since_last_stage_change
            , sales_cycle_days
            , is_close_date_in_past
            , net_tcv
            , net_tcv/1000                                      AS th_net_tcv
            , net_margin
            , net_margin/1000                                   AS th_net_margin
            , actual_margin
            , estimated_margin
            , software_margin
            , hardware_margin
            , tcv
            , mrr
            , mrr/1000                                          AS th_mrr
            , estimated_amount
            , tcv_remaining
            , tcv_or_est_margin
            , tcv_or_est_margin/1000                            AS th_tcv_or_est_margin
            , COALESCE(sme_rate,0)                              AS sme_rate
            , valid_from
            , valid_to
            , opportunity_duration_in_days
            , business_unit
            , CAST(refreshed_at AS DATETIME2)                   AS refreshed_at

        FROM [ssot].[sales_pipeline] s
        WHERE is_active = 1
        AND missing_active_tcv_or_est_margin = 0
        AND is_deleted = 'FALSE'
        AND (ROUND(tcv_or_est_margin, 0) <> 0 OR UPPER(business_unit) = 'COMMS')
    )

    , sales_rep_records AS (

        SELECT
            opportunity_key
            , sales_rep_key
            , 'owner' AS user_type
            , lead_key
            , account_key
            , opp_hist_key
            , telemarketer_key
            , deal_amount
            , is_closed
            , is_closed_won
            , is_active
            , close_date
            , estimated_close_date
            , contract_start_date
            , contract_end_date
            , last_stage_change_date
            , opportunity_created_date
            , probability
            , win_loss_reason
            , currency
            , days_since_last_stage_change
            , sales_cycle_days
            , is_close_date_in_past
            , ((100 - sme_rate) * net_tcv) / 100                    AS net_tcv
            , ((100 - sme_rate) * th_net_tcv) / 100                 AS th_net_tcv
            , ((100 - sme_rate) * net_margin) / 100                 AS net_margin
            , ((100 - sme_rate) * th_net_margin) / 100              AS th_net_margin
            , actual_margin
            , estimated_margin
            , software_margin
            , hardware_margin
            , tcv
            , ((100 - sme_rate) * mrr) / 100                        AS mrr
            , ((100 - sme_rate) * th_mrr) / 100                     AS th_mrr
            , estimated_amount
            , tcv_remaining
            , ((100 - sme_rate) * tcv_or_est_margin) / 100          AS tcv_or_est_margin
            , ((100 - sme_rate) * th_tcv_or_est_margin) / 100       AS th_tcv_or_est_margin
            , valid_from
            , valid_to
            , opportunity_duration_in_days
            , business_unit
            , refreshed_at

        FROM opp_details

    )

    , sme_records AS (

        SELECT
            opportunity_key
            , sme_key AS sales_rep_key
            , 'sme' AS user_type
            , lead_key
            , account_key
            , opp_hist_key
            , telemarketer_key
            , deal_amount
            , is_closed
            , is_closed_won
            , is_active
            , close_date
            , estimated_close_date
            , contract_start_date
            , contract_end_date
            , last_stage_change_date
            , opportunity_created_date
            , probability
            , win_loss_reason
            , currency
            , days_since_last_stage_change
            , sales_cycle_days
            , is_close_date_in_past
            , (sme_rate * net_tcv) / 100 AS net_tcv
            , (sme_rate * th_net_tcv) / 100 AS th_net_tcv
            , (sme_rate * net_margin) / 100 AS net_margin
            , (sme_rate * th_net_margin) / 100 AS th_net_margin
            , actual_margin
            , estimated_margin
            , software_margin
            , hardware_margin
            , tcv
            , (sme_rate * mrr) / 100 AS mrr
            , (sme_rate * th_mrr) / 100 AS th_mrr
            , estimated_amount
            , tcv_remaining
            , (sme_rate * tcv_or_est_margin) / 100 AS tcv_or_est_margin
            , (sme_rate * th_tcv_or_est_margin) / 100 AS th_tcv_or_est_margin
            , valid_from
            , valid_to
            , opportunity_duration_in_days
            , business_unit
            , refreshed_at

        FROM opp_details
        WHERE sme_key IS NOT NULL
        AND sme_rate > 0
    )

    , combined_records AS (

        SELECT 
            * 

        FROM sales_rep_records

        UNION ALL

        SELECT 
            * 

        FROM sme_records

    )

    , final AS (

        SELECT
            CASE WHEN o.opportunity_key IS NULL AND t.[Value] IS NOT NULL
                THEN target_key
                ELSE o.opportunity_key
            END AS opportunity_key
            , CASE WHEN o.sales_rep_key IS NULL AND t.[Value] IS NOT NULL
                THEN t.user_key
                ELSE o.sales_rep_key
            END sales_rep_key
            , CASE WHEN o.user_type IS NULL AND t.[Value] IS NOT NULL
                THEN 'sales target'
                ELSE o.user_type
            END AS user_type
            , CASE WHEN o.lead_key IS NULL AND t.[Value] IS NOT NULL
                THEN target_key
                ELSE o.lead_key
            END AS lead_key
            , CASE WHEN o.telemarketer_key IS NULL AND t.[Value] IS NOT NULL
                THEN user_key
                ELSE o.telemarketer_key
            END AS telemarketer_key
            , CASE WHEN o.account_key IS NULL AND t.[Value] IS NOT NULL
                THEN target_key
                ELSE o.account_key
            END AS account_key
            , CASE WHEN o.opp_hist_key IS NULL AND t.[Value] IS NOT NULL
                THEN target_key
                ELSE o.opp_hist_key
            END AS opp_hist_key
            , CASE WHEN o.deal_amount IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.deal_amount
            END AS deal_amount
            , CASE WHEN o.is_closed IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.is_closed
            END AS is_closed
            , CASE WHEN o.is_closed_won IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.is_closed_won
            END AS is_closed_won
            , CASE WHEN o.is_active IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.is_active
            END AS is_active
            , CASE WHEN o.close_date IS NULL AND t.[Value] IS NOT NULL
                THEN NULL
                ELSE o.close_date
            END AS close_date
            , CASE WHEN o.estimated_close_date IS NULL AND t.[Value] IS NOT NULL
                THEN NULL
                ELSE o.estimated_close_date
            END AS estimated_close_date
            , CASE WHEN o.contract_start_date IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_start_date
                ELSE o.contract_start_date
            END AS contract_start_date
            , CASE WHEN o.contract_end_date IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_start_date
                ELSE o.contract_end_date
            END AS contract_end_date
            , CASE WHEN o.last_stage_change_date IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_end_date
                ELSE o.last_stage_change_date
            END AS last_stage_change_date
            , CASE WHEN o.opportunity_created_date IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_start_date
                ELSE o.opportunity_created_date
            END AS opportunity_created_date
            , CASE WHEN o.probability IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.probability
            END AS probability
            , CASE WHEN o.win_loss_reason IS NULL AND t.[Value] IS NOT NULL
                THEN 'SALES TARGET'
                ELSE o.win_loss_reason
            END AS win_loss_reason
            , CASE WHEN o.currency IS NULL AND t.[Value] IS NOT NULL
                THEN 'GBP'
                ELSE o.currency
            END AS currency
            , CASE WHEN o.days_since_last_stage_change IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.days_since_last_stage_change
            END AS days_since_last_stage_change
            , CASE WHEN o.sales_cycle_days IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.sales_cycle_days
            END AS sales_cycle_days
            , CASE WHEN o.is_close_date_in_past IS NULL AND t.[Value] IS NOT NULL
                THEN CASE WHEN t.target_end_date > GETUTCDATE() THEN 0
                    ELSE 1 END
                ELSE o.is_close_date_in_past
            END AS is_close_date_in_past
            , CASE WHEN o.net_tcv IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.net_tcv
            END AS net_tcv
            , CASE WHEN o.th_net_tcv IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.th_net_tcv
            END AS th_net_tcv
            , CASE WHEN o.net_margin IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.net_margin
            END AS net_margin
            , CASE WHEN o.th_net_margin IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.th_net_margin
            END AS th_net_margin
            , CASE WHEN o.actual_margin IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.actual_margin
            END AS actual_margin
            , CASE WHEN o.estimated_margin IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.estimated_margin
            END AS estimated_margin
            , CASE WHEN o.software_margin IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.software_margin
            END AS software_margin
            , CASE WHEN o.hardware_margin IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.hardware_margin
            END AS hardware_margin
            , CASE WHEN o.tcv IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.tcv
            END AS tcv
            , CASE WHEN o.mrr IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.mrr
            END AS mrr
            , CASE WHEN o.th_mrr IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.th_mrr
            END AS th_mrr
            , CASE WHEN o.estimated_amount IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.estimated_amount
            END AS estimated_amount
            , CASE WHEN o.tcv_remaining IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.tcv_remaining
            END AS tcv_remaining
            , CASE WHEN o.tcv_or_est_margin IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.tcv_or_est_margin
            END AS tcv_or_est_margin
            , CASE WHEN o.th_tcv_or_est_margin IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.th_tcv_or_est_margin
            END AS th_tcv_or_est_margin
            , CASE WHEN o.valid_from IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_start_date
                ELSE o.valid_from
            END AS valid_from
            , CASE WHEN o.valid_to IS NULL AND t.[Value] IS NOT NULL
                THEN t.target_end_date
                ELSE o.valid_to
            END AS valid_to
            , CASE WHEN o.opportunity_duration_in_days IS NULL AND t.[Value] IS NOT NULL
                THEN 0
                ELSE o.opportunity_duration_in_days
            END AS opportunity_duration_in_days
            , CAST(t.[Value] AS DECIMAL(19,4)) AS target_amount
            , CAST(t.[Value] AS DECIMAL(19,4))/1000 AS th_target_amount
            , CAST(t.quarterly_value AS DECIMAL(19,4)) AS quarterly_target
            , CAST(t.yearly_value AS DECIMAL(19,4)) AS yearly_target
            , ROW_NUMBER() OVER (PARTITION BY
                CASE WHEN o.opportunity_key IS NULL AND t.[Value] IS NOT NULL
                    THEN t.target_key
                    ELSE o.opportunity_key
                END
                , CASE WHEN o.sales_rep_key IS NULL AND t.[Value] IS NOT NULL
                    THEN t.user_key
                    ELSE o.sales_rep_key
                END
                , o.business_unit
                ORDER BY
                CASE WHEN o.contract_end_date IS NULL AND t.[Value] IS NOT NULL
                    THEN t.target_end_date
                    ELSE o.contract_end_date
                END
            ) AS rn
            , (SELECT MAX(refreshed_at) AS refreshed_at FROM opp_details) AS refreshed_at
            
        FROM combined_records AS o
        FULL JOIN ssot.[target] AS t
            ON EOMONTH(CAST(contract_end_date AS DATE)) = t.target_end_date
            AND o.sales_rep_key = t.user_key AND t.user_key IS NOT NULL
            AND o.business_unit = t.Business_Unit
    )
    SELECT
        *
    INTO [datamart].[temp_sales_pipeline]
    FROM final
    WHERE rn = 1
    ;

    BEGIN TRY
        DROP TABLE if Exists [datamart].[fact_sales_pipeline]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        * 
    INTO [datamart].[fact_sales_pipeline]
    FROM [datamart].[temp_sales_pipeline]
    ;

    DROP TABLE [datamart].[temp_sales_pipeline]
    ;

END;
GO

