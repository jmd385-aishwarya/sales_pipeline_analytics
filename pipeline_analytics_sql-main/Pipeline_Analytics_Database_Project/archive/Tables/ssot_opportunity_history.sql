CREATE TABLE [archive].[ssot_opportunity_history] (
    [opportunity_key]    VARCHAR (255) NOT NULL,
    [opportunity_name]   VARCHAR (255) NULL,
    [lead_source]        VARCHAR (255) NULL,
    [sales_rep_key]      VARCHAR (255) NULL,
    [account_key]        VARCHAR (255) NULL,
    [deal_stage_key]     VARCHAR (255) NULL,
    [deal_stage_name]    VARCHAR (255) NULL,
    [amount]             FLOAT (53)    NULL,
    [weighted_amount]    FLOAT (53)    NULL,
    [created_at]         DATETIME2 (7) NULL,
    [close_date]         DATE          NULL,
    [last_modified_date] DATETIME2 (7) NULL
);
GO

