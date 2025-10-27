SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE   PROCEDURE [dbo].[sp_fact_pipeline]
AS
BEGIN
    
    DROP TABLE IF EXISTS [data_mart].[fact_pipeline];

    -- Fact pipeline table
    SELECT 
    opportunity_line_id
    ,data_loaded_at_date
    
    ,pipeline_stage
    ,pipeline_stage_order
    ,is_closed
    ,is_closed_won
    ,close_date
    ,is_close_date_in_past

    
    ,last_activity_date
    ,last_stage_change_date
    ,days_since_last_activity
    ,days_since_last_stage_change

    ,sales_cycle_days

    ,deal_amount
    ,weighted_deal_amount

    INTO 
        [data_mart].[fact_pipeline] 
    FROM 
        [ssot].[unified_pipeline]
    
END
GO
