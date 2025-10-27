CREATE TABLE [ssot].[pipeline_period_snapshot] (
    [period_start]    DATE            NULL,
    [period_end]      DATE            NULL,
    [opportunity_key] NVARCHAR (32)   NULL,
    [account_key]     NVARCHAR (32)   NULL,
    [sales_rep_key]   NVARCHAR (32)   NULL,
    [is_closed]       INT             NULL,
    [is_closed_won]   INT             NULL,
    [valid_from]      DATE            NULL,
    [valid_to]        DATE            NULL,
    [amount]          DECIMAL (19, 4) NULL,
    [refreshed_at]    DATETIME2 (7)   NULL,
    [close_date]      DATETIME2 (7)   NULL,
    [type]            VARCHAR (7)     NOT NULL
);
GO

