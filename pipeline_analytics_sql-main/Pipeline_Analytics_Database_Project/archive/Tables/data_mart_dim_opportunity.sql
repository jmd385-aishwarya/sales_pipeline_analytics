CREATE TABLE [archive].[data_mart_dim_opportunity] (
    [opportunity_key]          VARCHAR (255)  NOT NULL,
    [opportunity_hyperlink]    VARCHAR (510)  NULL,
    [opportunity_name]         VARCHAR (255)  NULL,
    [opportunity_type]         VARCHAR (255)  NULL,
    [sales_team]               VARCHAR (255)  NULL,
    [sales_team_region]        VARCHAR (255)  NULL,
    [opportunity_created_date] DATE           NULL,
    [win_loss_reason]          NVARCHAR (MAX) NULL,
    [currency]                 VARCHAR (255)  NULL,
    [opportunity_dim_1]        VARCHAR (255)  NULL,
    [opportunity_dim_2]        VARCHAR (255)  NULL,
    [opportunity_dim_3]        VARCHAR (255)  NULL,
    [opportunity_dim_4]        VARCHAR (255)  NULL,
    [opportunity_dim_5]        VARCHAR (255)  NULL
);
GO

