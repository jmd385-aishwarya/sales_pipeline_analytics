CREATE TABLE [archive].[ssot_opportunity] (
    [opportunity_key]        VARCHAR (255)  NOT NULL,
    [opportunity_name]       VARCHAR (255)  NULL,
    [opportunity_start_date] DATE           NULL,
    [opportunity_end_date]   DATE           NULL,
    [deal_type]              VARCHAR (255)  NULL,
    [lead_source]            VARCHAR (255)  NULL,
    [lead_score]             VARCHAR (255)  NULL,
    [chance_of_closing]      VARCHAR (255)  NULL,
    [closed_won_reason]      NVARCHAR (MAX) NULL,
    [currency]               VARCHAR (255)  NULL,
    [forecast_category]      VARCHAR (255)  NULL,
    [is_lead_or_opportunity] VARCHAR (255)  NULL,
    [last_activity_date]     DATETIME2 (7)  NULL,
    [sales_team]             VARCHAR (255)  NULL,
    [sales_team_region]      VARCHAR (255)  NULL,
    [created_at]             DATETIME2 (7)  NULL,
    [close_date]             DATE           NULL,
    [account_key]            VARCHAR (255)  NULL,
    [sales_rep_key]          VARCHAR (255)  NULL,
    [lead_key]               VARCHAR (255)  NULL,
    [deal_stage_key]         VARCHAR (255)  NULL,
    [deal_stage_name]        VARCHAR (255)  NULL,
    [last_modified_date]     DATETIME2 (7)  NULL
);
GO

