CREATE TABLE [archive].[ssot_stage_mapping] (
    [deal_stage_key]       VARCHAR (255) NOT NULL,
    [deal_stage_name]      VARCHAR (255) NULL,
    [is_closed]            BIT           NULL,
    [is_closed_won]        BIT           NULL,
    [pipeline_stage_order] INT           NULL,
    [deal_stage_order]     INT           NULL,
    [deal_stage_dim_1]     VARCHAR (255) NULL,
    [deal_stage_dim_2]     VARCHAR (255) NULL,
    [deal_stage_dim_3]     VARCHAR (255) NULL,
    [deal_stage_dim_4]     VARCHAR (255) NULL,
    [deal_stage_dim_5]     VARCHAR (255) NULL
);
GO

