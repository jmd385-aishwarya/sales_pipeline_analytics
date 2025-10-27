SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE   PROCEDURE [dbo].[ssot_sp_unified_pipeline]
AS
BEGIN
    
    DROP TABLE IF EXISTS [ssot].[unified_pipeline];

    WITH
    base_pipeline_data AS (
        SELECT
            
            -- IDs
            COALESCE(oli.id, opp.id)                                AS opportunity_line_id  -- Primary key - coalesce line item id with opp id in case no line item exists
            ,opp.deal_id                                            AS opportunity_id
            ,opp.loaded_at                                          AS data_loaded_at_date
            
            -- Deal stage & close information
            ,stg.deal_stage_name                                    AS pipeline_stage
            ,stg.deal_stage_order                                   AS pipeline_stage_order
            ,stg.is_closed                                          AS is_closed            -- should be bool
            ,stg.is_closed_won                                      AS is_closed_won        -- should be bool
            ,opp.close_date                                         AS close_date

            -- Optional contract start dates
            ,NULL                                                   AS contract_start_date
            ,NULL                                                   AS contract_end_date
                
            -- Activity dates
            ,opp.last_activity_date                                 AS last_activity_date
            ,opp.last_stage_change_date                             AS last_stage_change_date

            
            -- Created dates
            ,opp.lead_created_date                                  AS lead_created_date
            ,opp.created_date                                       AS opportunity_created_date

            -- Standard opportunity dimensions
            ,opp.deal_name                                          AS opportunity_name     
            ,opp.dealtype                                           AS opportunity_type
            ,NULL                                                   AS lead_source
            ,NULL                                                   AS lead_score           -- This is included in case in case rolled out alongside lead scoring initiative
            ,opp.deal_stage_probability                             AS probability
            ,opp.win_loss_reason                                    AS win_loss_reason  
            ,opp.deal_currency_code                                 AS currency             -- Currency if using multiple
            
            -- Owner information
            ,opp.deal_owner                                         AS opportunity_owner    -- Sales rep who owns the opp
            ,NULL                                                   AS sales_team           -- Sales team that rep is part of

            -- Customer IDs - two slots in case multiple levels / ids need to be included
            ,cust.id                                                AS customer_level_0
            ,cust.parent_id                                         AS customer_level_1
            -- Customer name
            ,cust.name                                              AS customer_name
            ,cust.country                                           AS customer_country
            ,cust.region                                            AS customer_region
            
            -- Product - three slots included for different levels of product grouping
            ,oli.product_id                                         AS product_level_0
            ,oli.hs_sku                                             AS product_level_1
            ,oli.product_name                                       AS product_level_2

            
            -- Standard dimension slots - add dimensions in here as required
            ,NULL                                                   AS dimension_1
            ,NULL                                                   AS dimension_2
            ,NULL                                                   AS dimension_3
            ,NULL                                                   AS dimension_4
            ,NULL                                                   AS dimension_5
            ,NULL                                                   AS dimension_6
            ,NULL                                                   AS dimension_7
            ,NULL                                                   AS dimension_8
            ,NULL                                                   AS dimension_9
            ,NULL                                                   AS dimension_10

            -- Amounts
            ,opp.amount                                             AS deal_amount                  -- Should be in converted currency to company currency
            ,opp.weighted_amount                                    AS probability_weighted_amount

        FROM raw.opportunities AS opp 
        LEFT JOIN raw.opportunity_line_items AS oli
            ON oli.opportunity_id = opp.id 
        LEFT JOIN raw.customer AS cust
        LEFT JOIN raw.deal_stages AS stg
            ON opp.deal_stage_id = stg.deal_stage_id   
    )

    -- Add calculated dimensions
    SELECT
        base.*

            -- Opportunity hyperlink - use this for click through back to CRM
            ,'https://mycrm.com/opportunities/' + opportunity_id    AS opportunity_hyperlink 

            -- Calc days since last activity & stage change
            ,DATEDIFF(DAY, base.last_activity_date, GetDate())      AS days_since_last_activity
            ,DATEDIFF(DAY, base.last_stage_change_date, GetDate())  AS days_since_last_stage_change
         
            -- Calculating opportunity sales cycle days (closed only)
            ,CASE
                WHEN base.is_closed = true THEN DATEDIFF(DAY, opp.create_date, opp.close_date)         
            END                                                     AS sales_cycle_days
         
            -- Checking if close date is in the past
            ,CASE
                WHEN opp.is_closed = false AND opp.close_date < GETDATE() THEN true 
                ELSE false
            END                                                     AS is_close_date_in_past

    INTO [ssot].[unified_pipeline]
    FROM base_pipeline_data as base
   
END
GO
