SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[sp_pipeline_movements]
AS
BEGIN
    -- Check if the target table exists; if it does, drop it
    IF OBJECT_ID('[dbo].[sp_pipeline_movements]', 'U') IS NOT NULL
    BEGIN
        DROP TABLE [data_mart].[pipeline_conversion]
    END;
--------------
/* The CALENDAR table generates a distinct list of the first day of each month */
--------------
WITH CALENDAR AS (
    SELECT DISTINCT
        FirstDayOfMonth AS month
    FROM
        [ssot].[calendar]
)
/* 
The OPPORTUNITY table selects all columns from [silver].[unified_pipeline] and calculates the 
created_month and closed_month for each opportunity. 
- created_month is the start of the month when the opportunity was created
- closed_month is the start of the month when the opportunity was closed
*/
, OPPORTUNITY AS (
    SELECT *,
        CAST(DATEADD(MONTH, DATEDIFF(MONTH, 0, opportunity_created_date), 0) AS DATE) AS created_month,
        CAST(DATEADD(MONTH, DATEDIFF(MONTH, 0, close_date), 0) AS DATE) AS closed_month
    FROM
        [ssot].[unified_pipeline]
)
-- MAKE SURE TO INCLUDE ALL REQUIRED COLUMNS
, OPP_COMBINED AS (
    SELECT 
        c.month,
        o.opportunity_id as deal_key,
        -- o.deal_key,
        -- o.owner_key,
        -- o.owner_role,
        o.lead_source AS opp_generated_source,
        -- CASE 
        --     WHEN (o.inbound_sourced = "true" OR o.inbound_sourced = 1) THEN "Inbound"
        --     WHEN (o.inbound_sourced = "false" OR o.inbound_sourced = 0) THEN "Outbound"
        --     WHEN (o.inbound_sourced = "SELF GEN") THEN "Self Generated"
        --     ELSE o.inbound_sourced  
        -- END                                                         AS inbound_sourced ,
        -- o.account_name,
        o.opportunity_name,  
        o.customer_country                                             AS billing_country,
        -- CASE 
        --     WHEN o.billing_country_new = "denmark" THEN "Denmark"
        --     WHEN o.billing_country_new = "finland" THEN "Finland"
        --     WHEN o.billing_country_new = "france" THEN "France"
        --     WHEN o.billing_country_new = "germany" THEN "Germany"
        --     WHEN o.billing_country_new = "iceland" THEN "Iceland"
        --     WHEN o.billing_country_new = "ireland" THEN "Ireland"
        --     WHEN o.billing_country_new = "netherlands" THEN "Netherlands"
        --     WHEN o.billing_country_new = "spain" THEN "Spain"
        --     WHEN o.billing_country_new = "sweden" THEN "Sweden"
        --     WHEN o.billing_country_new = "united states" OR o.billing_country_new = "US" THEN "United States"
        --     WHEN o.billing_country_new = "united kingdom" OR o.billing_country_new = "UK" or o.billing_country_new = "United kingdom" THEN "United Kingdom"
        --     WHEN o.billing_country_new = "TUR" THEN "Turkey"
        --     ELSE o.billing_country_new
        -- END                                                          AS billing_country,
        o.pipeline_stage                                                AS stage,
        -- o.age,
        o.created_month,
        o.closed_month,
        -- o.arr_converted, 
        o.deal_amount,           
        -- CASE
        --     WHEN o.industry = "NaN" THEN NULL
        --     WHEN o.industry = "" THEN NULL
        --     ELSE o.industry
        -- END                                                         AS industry,
        -- CASE
        --     -- WHEN o.greenfield = "NaN" THEN "Greenfield N/A"
        --     WHEN o.greenfield = "" THEN NULL
        --     ELSE o.greenfield
        -- END                                                         AS greenfield,
        -- CASE
        --     WHEN o.existing_provider = "Knowbe4" THEN "KnowBe4"
        --     WHEN o.existing_provider = "Nonedisclosed" THEN "Nondisclosed"
        --     WHEN o.existing_provider = "" THEN NULL
        --     ELSE o.existing_provider
        -- END                                                         AS existing_provider,                        
        -- CASE
        --     -- WHEN o.competitive_vendor = "NaN" THEN "None"
        --     WHEN o.competitive_vendor = "Knowbe4" THEN "KnowBe4"
        --     WHEN o.competitive_vendor = "Nonedisclosed" THEN "Nondisclosed"
        --     ELSE o.competitive_vendor
        -- END                                                         AS competitive_vendor,
        -- CASE 
        --     WHEN o.definition = "Local completitor" THEN "Local competitor"
        --     WHEN o.definition = "best-of-suite" THEN "Best-of-suite"
        --     ELSE o.definition                               
        -- END                                                         AS competitor_definition,             
        -- o.rep_join_date,
        -- o.rep_end_date,
        CASE 
            WHEN c.month = o.created_month THEN 1 ELSE 0
        END                                                         AS added_flag,
        CASE 
            WHEN c.month = o.closed_month THEN 0 ELSE 1
        END                                                         AS open_flag,
        CASE 
            WHEN (c.month = o.closed_month 
            AND o.pipeline_stage IN( 'Deal Won','Won','Project Won')) THEN 1 ELSE 0
        END                                                         AS won_flag,
        CASE 
            WHEN (c.month = o.closed_month 
            AND o.pipeline_stage IN('Lost','Deal Lost','Project Lost')) THEN 1 ELSE 0
        END                                                         AS lost_flag
        -- CASE
        --     WHEN o.competitive_vendor = "null" THEN NULL
        --     WHEN (c.month = o.created_month
        --     AND o.competitive_vendor NOT IN ("None", "Not Competitive")) THEN 1 ELSE 0
        --     --WHEN (c.month = o.created_month
        --     --AND o.competitive_vendor IN ("None", "Not Competitive")) THEN 0
        -- END                                                         AS competitive_deals_flag,
        -- CASE
        --     WHEN o.greenfield = "Greenfield" OR o.greenfield = "NaN" THEN 1 ELSE 0
        -- END                                                         AS greenfield_flag
    FROM 
        OPPORTUNITY AS o
    LEFT JOIN 
        CALENDAR AS c
    ON c.month BETWEEN o.created_month AND o.closed_month
)
-- INCLUDE ALL NECESSARY LM FLAGS
,fact_sales_pipeline as(
SELECT 
    o.*,
    -- CASE
    --     WHEN o.month > o.rep_end_date OR o.month IS NULL THEN "Null"
    --     WHEN DATEDIFF(MONTH, o.rep_join_date, o.month) < 6   THEN "Less than 6 months"
    --     WHEN DATEDIFF(MONTH, o.rep_join_date, o.month) >= 6 AND DATEDIFF(MONTH, o.rep_join_date, o.month) < 12 THEN "6-12 months"
    --     ELSE "> 12 months"
    -- END                                                         AS rep_experience,
    YEAR(o.created_month) AS open_year,
    YEAR(o.closed_month) AS close_year,
    LAG(added_flag) OVER (PARTITION BY deal_key ORDER BY month) AS added_flag_lm,
    LAG(open_flag)  OVER (PARTITION BY deal_key ORDER BY month) AS open_flag_lm,
    LAG(won_flag)   OVER (PARTITION BY deal_key ORDER BY month) AS won_flag_lm,
    LAG(lost_flag)  OVER (PARTITION BY deal_key ORDER BY month) AS lost_flag_lm
FROM
    OPP_COMBINED o
)
,SALES_PIPELINE AS (
    SELECT 
        month,
        deal_key,
        -- owner_key,
        -- owner_role,
        -- inbound_sourced,
        -- account_name,
        opportunity_name,
        billing_country,
        -- arr_converted,
        deal_amount,
        stage,
        added_flag,
        open_flag,
        won_flag,
        lost_flag,
        -- competitive_deals_flag,
        added_flag_lm,
        open_flag_lm,
        won_flag_lm,
        lost_flag_lm
    FROM 
        fact_sales_pipeline
)
-- Retrieve total deal value for each type of deal
,DEAL_TYPES AS (
    SELECT
        month,
        deal_key,
        -- owner_key,
        -- owner_role,
        -- inbound_sourced,
        -- account_name,
        opportunity_name,
        billing_country,
        stage,
        'BOP'                               AS deal_type,
        CASE
            WHEN open_flag_lm = 1 THEN deal_amount ELSE 0
        END                                                              AS arr_converted
        -- competitive_deals_flag
    FROM 
        SALES_PIPELINE

    UNION ALL

    SELECT
        month,
        deal_key,
        -- owner_key,
        -- owner_role,
        -- inbound_sourced,
        -- account_name,
        opportunity_name,
        billing_country,
        stage,
        'Added'                            AS deal_type,
        CASE
            WHEN (added_flag = 1) THEN deal_amount ELSE 0
        END                                                              AS arr_converted
        -- competitive_deals_flag
    FROM 
        SALES_PIPELINE

    UNION ALL

    SELECT
        month,
        deal_key,
        -- owner_key,
        -- owner_role,
        -- inbound_sourced,
        -- account_name,
        opportunity_name,
        billing_country,
        stage,
        'Won'                              AS deal_type,
        CASE
            WHEN (won_flag = 1)THEN deal_amount * -1 ELSE 0
        END                                                              AS arr_converted
        -- competitive_deals_flag
    FROM 
        SALES_PIPELINE        
    
    UNION ALL

    SELECT
        month,
        deal_key,
        -- owner_key,
        -- owner_role,
        -- inbound_sourced,
        -- account_name,
        opportunity_name,
        billing_country,
        stage,
        'Lost'                              AS deal_type,
        CASE
            WHEN (lost_flag = 1) THEN deal_amount * -1 ELSE 0
        END                                                              AS arr_converted
        -- competitive_deals_flag
    FROM 
        SALES_PIPELINE        

    UNION ALL

    SELECT
        month,
        deal_key,
        -- owner_key,
        -- owner_role,
        -- inbound_sourced,
        -- account_name,
        opportunity_name,
        billing_country,
        stage,
        'EOP'                               AS deal_type,
        CASE
            WHEN open_flag = 1 THEN deal_amount ELSE 0
        END                                                              AS arr_converted
        -- competitive_deals_flag
    FROM 
        SALES_PIPELINE
)
SELECT * INTO [data_mart].[pipeline_movements] FROM DEAL_TYPES ;
END
GO