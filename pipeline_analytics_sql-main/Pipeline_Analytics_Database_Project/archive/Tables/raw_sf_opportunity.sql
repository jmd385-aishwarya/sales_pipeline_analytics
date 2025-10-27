CREATE TABLE [archive].[raw_sf_opportunity] (
    [AccountId]              VARCHAR (255) NULL,
    [Probability]            VARCHAR (255) NULL,
    [CloseDate]              DATE          NULL,
    [closed_won_reason]      INT           NULL,
    [CreatedDate]            DATETIME2 (7) NULL,
    [currency]               INT           NULL,
    [deal_stage_key]         INT           NULL,
    [StageName]              VARCHAR (255) NULL,
    [Type]                   VARCHAR (255) NULL,
    [ForecastCategory]       VARCHAR (255) NULL,
    [is_lead_or_opportunity] INT           NULL,
    [LastActivityDate]       DATETIME2 (7) NULL,
    [LastModifiedDate]       DATETIME2 (7) NULL,
    [lead_key]               INT           NOT NULL,
    [lead_score]             INT           NULL,
    [LeadSource]             VARCHAR (255) NULL,
    [opportunity_end_date]   INT           NULL,
    [Id]                     VARCHAR (255) NOT NULL,
    [Name]                   VARCHAR (255) NULL,
    [opportunity_start_date] INT           NULL,
    [OwnerId]                VARCHAR (255) NULL,
    [sales_team]             INT           NULL,
    [sales_team_region]      INT           NULL
);
GO

