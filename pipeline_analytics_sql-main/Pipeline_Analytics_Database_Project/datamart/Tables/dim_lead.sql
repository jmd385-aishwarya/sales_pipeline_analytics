CREATE TABLE [datamart].[dim_lead] (
    [lead_id]           NVARCHAR (MAX) NOT NULL,
    [lead_name]         VARCHAR (39)   NULL,
    [company_name]      VARCHAR (42)   NULL,
    [lead_source]       VARCHAR (27)   NULL,
    [lead_category]     VARCHAR (11)   NULL,
    [lead_tier]         TINYINT        NULL,
    [subject]           NVARCHAR (MAX) NOT NULL,
    [sales_rep_id]      NVARCHAR (MAX) NOT NULL,
    [lead_created_date] DATETIME2 (7)  NULL,
    [refreshed_at]      DATETIME2 (7)  NULL,
    [lead_key]          VARCHAR (32)   NULL
);
GO

