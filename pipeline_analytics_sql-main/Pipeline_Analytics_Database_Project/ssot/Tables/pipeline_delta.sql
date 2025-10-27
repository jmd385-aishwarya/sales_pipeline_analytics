CREATE TABLE [ssot].[pipeline_delta] (
    [opportunity_key] NVARCHAR (32)   NULL,
    [account_key]     NVARCHAR (32)   NULL,
    [sales_rep_key]   NVARCHAR (32)   NULL,
    [close_date]      DATETIME2 (7)   NULL,
    [prev_close_date] DATETIME2 (7)   NULL,
    [refreshed_at]    DATETIME2 (7)   NULL,
    [period_start]    DATE            NULL,
    [period_end]      DATE            NULL,
    [type]            VARCHAR (7)     NOT NULL,
    [bop]             DECIMAL (19, 4) NULL,
    [new_pipeline]    DECIMAL (19, 4) NULL,
    [increase]        DECIMAL (19, 4) NULL,
    [decrease]        DECIMAL (19, 4) NULL,
    [closed_won]      DECIMAL (19, 4) NULL,
    [closed_lost]     DECIMAL (19, 4) NULL,
    [eop]             DECIMAL (19, 4) NULL
);
GO

