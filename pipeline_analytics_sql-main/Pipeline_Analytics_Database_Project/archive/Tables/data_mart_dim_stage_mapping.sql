CREATE TABLE [archive].[data_mart_dim_stage_mapping] (
    [deal_stage_key]       CHAR (32)      NULL,
    [deal_stage_id]        NVARCHAR (MAX) NULL,
    [deal_stage_name]      NVARCHAR (MAX) NULL,
    [deal_group_id]        NVARCHAR (MAX) NULL,
    [is_closed]            VARCHAR (5)    NOT NULL,
    [is_closed_won]        VARCHAR (5)    NOT NULL,
    [pipeline_stage_order] INT            NOT NULL,
    [deal_stage_order]     INT            NOT NULL,
    [deal_stage_dim_1]     INT            NULL,
    [deal_stage_dim_2]     INT            NULL,
    [deal_stage_dim_3]     INT            NULL,
    [deal_stage_dim_4]     INT            NULL,
    [deal_stage_dim_5]     INT            NULL
);
GO

