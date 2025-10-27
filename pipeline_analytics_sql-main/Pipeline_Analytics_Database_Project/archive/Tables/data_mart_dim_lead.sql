CREATE TABLE [archive].[data_mart_dim_lead] (
    [lead_key]            VARCHAR (255) NOT NULL,
    [lead_name]           VARCHAR (255) NULL,
    [lead_source]         VARCHAR (255) NULL,
    [lead_score]          INT           NULL,
    [lead_campaign]       VARCHAR (255) NULL,
    [lead_created_date]   DATE          NULL,
    [lead_converted_date] DATE          NULL,
    [lead_dim_1]          VARCHAR (255) NULL,
    [lead_dim_2]          VARCHAR (255) NULL,
    [lead_dim_3]          VARCHAR (255) NULL,
    [lead_dim_4]          VARCHAR (255) NULL,
    [lead_dim_5]          VARCHAR (255) NULL
);
GO

