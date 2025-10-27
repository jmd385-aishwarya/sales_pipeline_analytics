CREATE TABLE [archive].[raw_sf_opportunity_line_item] (
    [TotalPrice]       FLOAT (53)    NULL,
    [billing_status]   INT           NULL,
    [country]          INT           NULL,
    [reatedDate]       DATETIME2 (7) NULL,
    [CreatedDate]      DATE          NULL,
    [OpportunityId]    VARCHAR (255) NULL,
    [Id]               VARCHAR (255) NOT NULL,
    [Product2Id]       VARCHAR (255) NULL,
    [Quantity]         FLOAT (53)    NULL,
    [LastModifiedDate] DATETIME2 (7) NULL,
    [weighted_amount]  INT           NULL
);
GO

