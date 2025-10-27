CREATE TABLE [archive].[ssot_pipeline_period_snapshot] (
    [period_start]    DATE            NULL,
    [period_end]      DATE            NULL,
    [opportunity_key] VARCHAR (255)   NULL,
    [account_key]     VARCHAR (255)   NULL,
    [sales_rep_key]   VARCHAR (255)   NULL,
    [is_closed]       BIT             NULL,
    [is_closed_won]   BIT             NULL,
    [amount]          DECIMAL (18, 2) NULL,
    [close_date]      DATE            NULL
);
GO

