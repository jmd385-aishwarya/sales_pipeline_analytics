SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE   PROCEDURE [dbo].[sp_fact_pipeline_conversion]
AS
BEGIN

    DROP TABLE IF EXISTS [gold].[fact_pipeline_conversion];



    WITH 
        get_next_order_stage AS (
        SELECT
            *
            ,LEAD(pipeline_stage_order) OVER(PARTITION BY opportunity_id ORDER BY stage_entered_date)   AS next_pipeline_stage_order
            ,LEAD(is_closed) OVER(PARTITION BY opportunity_id ORDER BY stage_entered_date)              AS next_is_closed
            ,LEAD(is_closed_won) OVER(PARTITION BY opportunity_id ORDER BY stage_entered_date)          AS next_is_closed_won
            ,LAG(pipeline_stage_order) OVER(PARTITION BY opportunity_id ORDER BY stage_entered_date)    AS last_pipeline_stage_order
        FROM group_by_stage 
    )

    -- Sometimes opportunities can move out of one stage into the same stage, remove these
    ,filter_changes_from_same_stage AS (
        SELECT
            opportunity_id
            ,pipeline_stage
            ,pipeline_stage_order
            ,is_closed
            ,is_closed_won
            ,valid_from_date
            ,valid_to_date
            ,next_pipeline_stage_order
            ,next_is_closed
            ,next_is_closed_won

        FROM get_next_order_stage
        WHERE last_pipeline_stage_order <> pipeline_stage_order

    )


    SELECT
        opportunity_id
        ,pipeline_stage
        ,pipeline_stage_order
        ,valid_from_date
        ,valid_to_date
        ,DATEDIFF(DAY, valid_from_date, COALESCE(valid_to_date, GetDate())) AS days_in_stage

        ,CASE
            WHEN next_is_closed = 1 AND next_is_closed_won = 0      THEN 'Lost / disqualified'
            WHEN next_is_closed = 1 AND next_is_closed_won = 1      THEN 'Won'
            WHEN next_pipeline_stage_order > pipeline_stage_order   THEN 'Progressed to next stage'
            WHEN next_pipeline_stage_order < pipeline_stage_order   THEN 'Regressed to previous stage'            
            WHEN next_pipeline_stage_order IS NULL                  THEN 'Remaining in stage'
            ELSE 'Remaining in stage'
        END AS pipeline_stage_movement
    
    INTO 
        [gold].[fact_pipeline_conversion]    
    FROM filter_changes_from_same_stage

END
GO
