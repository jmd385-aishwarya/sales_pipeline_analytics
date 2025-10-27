CREATE TABLE [datamart].[fact_sales_waterfall] (
    [opportunity_key] NVARCHAR (32)   NULL,
    [account_key]     NVARCHAR (32)   NULL,
    [sales_rep_key]   NVARCHAR (32)   NULL,
    [close_date]      DATETIME2 (7)   NULL,
    [prev_close_date] DATETIME2 (7)   NULL,
    [refreshed_at]    DATETIME2 (7)   NULL,
    [period_start]    DATE            NULL,
    [period_end]      DATE            NULL,
    [type]            VARCHAR (7)     NOT NULL,
    [kpi]             NVARCHAR (128)  NULL,
    [kpi_value]       DECIMAL (19, 4) NULL,
    [th_kpi_value]    DECIMAL (24, 9) NULL
);
GO

