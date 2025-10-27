CREATE TABLE [archive].[raw_stage_mapping] (
    [deal_stage_id]        NVARCHAR (MAX) NULL,
    [deal_stage_name]      NVARCHAR (MAX) NULL,
    [is_closed]            VARCHAR (5)    NULL,
    [is_closed_won]        VARCHAR (5)    NULL,
    [pipeline_stage_order] INT            NULL,
    [deal_stage_order]     INT            NULL
);
GO

