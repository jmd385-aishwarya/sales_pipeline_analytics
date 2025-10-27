SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER PROCEDURE [dbo].[sp_pipeline_conversion_rate]
AS
BEGIN
    -- Check if the target table exists; if it does, drop it
    IF OBJECT_ID('[dbo].[sp_pipeline_conversion_rate]', 'U') IS NOT NULL
    BEGIN
        DROP TABLE [data_mart].[pipeline_conversion]
    END;

    WITH Source as (
    SELECT *
    FROM [ssot].[unified_pipeline_history]  
    )
/* This stored procedure processes pipeline data to determine the stages of deals, the duration spent in each stage, 
 and generates a flag to indicate the status of the deal progression.*/
,RankedData AS (
    SELECT
        opportunity_line_id,
        opportunity_id,
        stage_left_date,
        pipeline_stage,
        deal_stage_order,
        ROW_NUMBER() OVER (PARTITION BY opportunity_id ORDER BY stage_left_date) AS rn
    FROM
        Source
)

/* Calculates the minimum and maximum 'stage_change_date' for each 'opportunity_line_id', 
    -- 'opportunity_id', and 'stages_of_deal_name' to get the duration spent in each stage.*/

,get_min_max_dates as(
    SELECT
        opportunity_line_id
        ,opportunity_id
        ,pipeline_stage as deal_stage_name
        ,deal_stage_order
        ,min(CAST(stage_left_date as datetime2)) as min_date_in_stage
        ,max(CAST(stage_left_date as datetime2)) as max_date_in_stage
    FROM
        RankedData
    WHERE
        pipeline_stage is not null
        group by opportunity_line_id, opportunity_id, pipeline_stage, deal_stage_order
)

/* Determines the minimum and maximum stage order for each 'opportunity_id' to 
identify the overall stage progression.*/

,get_min_max_order_stage as(

    select opportunity_id, 
        min(deal_stage_order) as min_stage_order, 
        max(deal_stage_order) as max_stage_order 
    from get_min_max_dates 
    where deal_stage_order!=999 group by opportunity_id

)

-- Joins the stage order data with the min and max stage orders to prepare for flag generation.
,fetch_stage_orders as(

    select 
        a.*,
        b.min_stage_order, 
                b.max_stage_order 
    from get_min_max_dates as a 
        left join get_min_max_order_stage as b 
            on a.opportunity_id=b.opportunity_id
)
-- Generates a flag indicating the deal's status based on its stage progression.

,gen_stage_flag as(

    select *,
        CASE
            WHEN min_stage_order = max_stage_order THEN 'Remaining in stage'
            WHEN min_stage_order = -1  THEN 'Lost / disqualified'
            WHEN max_stage_order = 4 THEN 'Deal Won'
            WHEN min_stage_order < max_stage_order THEN 'Progressed to next stage'

        END AS funnel_flag

    FROM fetch_stage_orders
) 
    SELECT * INTO [data_mart].[pipeline_conversion] FROM gen_stage_flag where deal_stage_order!=999;
END
GO
