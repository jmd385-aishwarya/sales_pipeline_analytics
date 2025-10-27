SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE   PROCEDURE [dbo].[sp_dim_pipeline]
AS
BEGIN
    
    DROP TABLE IF EXISTS [data_mart].[dim_pipeline];

    SELECT 
    -- IDs
    opportunity_line_id
    ,opportunity_id
    ,opportunity_hyperlink
        
    -- Created dates
    ,lead_created_date
    ,opportunity_created_date
    
    -- Standard opportunity information
    ,opportunity_name
    ,opportunity_type
    ,lead_source
    ,lead_score
    ,probability
    ,win_loss_reason
    ,currency
    
    -- Owner information
    ,opportunity_owner
    ,sales_team
    
    -- Customer information
    ,customer_level_0
    ,customer_level_1
    ,customer_name
    ,customer_country
    ,customer_region
    
    -- Product information
    ,product_level_0
    ,product_level_1
    ,product_level_2
    
    -- Standard dimensions
    ,dimension_1
    ,dimension_2
    ,dimension_3
    ,dimension_4
    ,dimension_5
    ,dimension_6
    ,dimension_7
    ,dimension_8
    ,dimension_9
    ,dimension_10

    INTO 
        [data_mart].[dim_pipeline] 
    FROM 
        [ssot].[unified_pipeline]

END
GO
