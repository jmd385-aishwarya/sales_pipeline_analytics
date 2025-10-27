CREATE TABLE [archive].[ssot_opportunity_line_item] (
    [opportunity_line_key] VARCHAR (255) NOT NULL,
    [opportunity_key]      VARCHAR (255) NULL,
    [amount]               FLOAT (53)    NULL,
    [weighted_amount]      FLOAT (53)    NULL,
    [billing_status]       VARCHAR (255) NULL,
    [created_date]         DATE          NULL,
    [country]              VARCHAR (255) NULL,
    [product_key]          VARCHAR (255) NULL,
    [quantity]             FLOAT (53)    NULL,
    [created_at]           DATETIME2 (7) NULL,
    [updated_at]           DATETIME2 (7) NULL
);
GO

