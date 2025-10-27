CREATE TABLE [archive].[data_mart_fact_sales_pipeline_conversion] (
    [opportunity_key]         VARCHAR (255) NOT NULL,
    [pipeline_stage]          VARCHAR (255) NULL,
    [pipeline_stage_order]    INT           NULL,
    [days_in_stage]           INT           NULL,
    [pipeline_stage_movement] VARCHAR (27)  NOT NULL,
    [data_loaded_at]          DATETIME2 (7) NULL
);
GO

