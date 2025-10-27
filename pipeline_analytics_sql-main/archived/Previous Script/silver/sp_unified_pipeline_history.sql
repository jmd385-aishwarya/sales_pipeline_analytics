SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER   PROCEDURE [dbo].[sp_unified_pipeline_history]
AS
BEGIN

    DROP TABLE IF EXISTS [ssot].[unified_pipeline_history];

-- TODO: Maybe to add olis
WITH
    base_stages AS (
        
        SELECT 
            COALESCE(oli.opportunity_line_id, hist.opportunity_id)  AS opportunity_line_id
            ,hist.opportunity_id                                    AS opportunity_id
            ,stg.deal_stage_name                                    AS pipeline_stage            
            ,stg.pipeline_stage_order                               AS pipeline_stage_order
            ,stg.is_closed                                             AS is_closed
            ,stg.is_closed_won                                      AS is_closed_won      
            ,opp.close_date                                         AS close_date
            ,hist.lastmodified_date                                 AS valid_from_date
            ,TRY_CONVERT(DECIMAL(18,2),hist.amount)                 AS amount
            ,TRY_CONVERT(DECIMAL(18,2),opp.weighted_amount)         AS weighted_amount
       
    FROM [raw].[opportunity_history] AS hist
    LEFT JOIN [raw].[opportunity_line_item] AS oli
        ON hist.opportunity_id = oli.opportunity_id
    LEFT JOIN [raw].[opportunity] AS opp
        ON hist.opportunity_id = opp.opportunity_id
    INNER JOIN [raw].[stage_mapping] AS stg 
        ON hist.opportunity_stage_id = stg.deal_stage_id             
    )

    SELECT
        *
        ,LEAD(valid_from_date) OVER(PARTITION BY opportunity_id ORDER BY valid_from_date) AS stage_left_date
        ,CASE
            WHEN pipeline_stage = 'Opportunity Inception' THEN 0
            WHEN pipeline_stage = 'Make It Real' THEN 1
            WHEN pipeline_stage = 'Build The Proposition' THEN 2
            WHEN pipeline_stage = 'Propose & Negotiate' THEN 3
            WHEN pipeline_stage in ('Deal - Won','Deal Won', 'Project Won') THEN 4
            WHEN pipeline_stage in ( 'Lost' ,'Deal Lost', 'Lost', 'Project Lost') THEN -1
            ELSE 999
        END AS deal_stage_order
    
    INTO [ssot].[unified_pipeline_history]
    FROM base_stages where pipeline_stage_order IS NOT NULL
END
GO
