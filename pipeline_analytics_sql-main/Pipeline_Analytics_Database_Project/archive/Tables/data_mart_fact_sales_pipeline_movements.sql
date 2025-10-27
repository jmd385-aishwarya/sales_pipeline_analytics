CREATE TABLE [archive].[data_mart_fact_sales_pipeline_movements] (
    [opportunity_key]    VARCHAR (255)   NULL,
    [account_key]        VARCHAR (255)   NULL,
    [sales_rep_key]      VARCHAR (255)   NULL,
    [close_date]         DATE            NULL,
    [prev_close_date]    DATE            NULL,
    [period_start]       DATE            NULL,
    [period_end]         DATE            NULL,
    [bop]                DECIMAL (18, 2) NULL,
    [delta_new_pipeline] DECIMAL (18, 2) NULL,
    [delta_increase]     DECIMAL (19, 2) NULL,
    [delta_decrease]     DECIMAL (19, 2) NULL,
    [delta_closed_won]   DECIMAL (18, 2) NULL,
    [delta_closed_lost]  DECIMAL (18, 2) NULL,
    [eop]                DECIMAL (18, 2) NULL
);
GO

