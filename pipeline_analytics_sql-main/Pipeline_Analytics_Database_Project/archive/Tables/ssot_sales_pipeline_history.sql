CREATE TABLE [archive].[ssot_sales_pipeline_history] (
    [opportunity_key]      VARCHAR (255)   NOT NULL,
    [sales_rep_key]        VARCHAR (255)   NULL,
    [account_key]          VARCHAR (255)   NULL,
    [deal_stage_key]       VARCHAR (255)   NOT NULL,
    [pipeline_stage]       VARCHAR (255)   NULL,
    [pipeline_stage_order] INT             NULL,
    [is_closed]            BIT             NULL,
    [is_closed_won]        BIT             NULL,
    [amount]               DECIMAL (18, 2) NULL,
    [weighted_amount]      DECIMAL (18, 2) NULL,
    [created_at]           DATE            NULL,
    [close_date]           DATE            NULL,
    [valid_from]           DATETIME2 (7)   NULL,
    [valid_to]             DATETIME2 (7)   NULL
);
GO

