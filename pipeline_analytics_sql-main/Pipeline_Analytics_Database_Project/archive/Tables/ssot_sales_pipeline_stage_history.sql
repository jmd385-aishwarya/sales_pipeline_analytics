CREATE TABLE [archive].[ssot_sales_pipeline_stage_history] (
    [opportunity_key]      VARCHAR (255) NOT NULL,
    [sales_rep_key]        VARCHAR (255) NULL,
    [account_key]          VARCHAR (255) NULL,
    [pipeline_stage]       VARCHAR (255) NULL,
    [pipeline_stage_order] INT           NULL,
    [is_closed]            BIT           NULL,
    [is_closed_won]        BIT           NULL,
    [days_in_stage]        INT           NULL,
    [stage_entered_date]   DATETIME2 (7) NULL,
    [stage_left_date]      DATETIME2 (7) NULL
);
GO

