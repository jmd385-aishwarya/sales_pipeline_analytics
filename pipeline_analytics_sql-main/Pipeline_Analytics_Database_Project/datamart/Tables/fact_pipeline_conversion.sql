CREATE TABLE [datamart].[fact_pipeline_conversion] (
    [opportunity_key]         NVARCHAR (32)   NULL,
    [sales_rep_key]           NVARCHAR (32)   NULL,
    [account_key]             NVARCHAR (32)   NULL,
    [opportunity_close_date]  DATETIME2 (7)   NULL,
    [estimated_close_date]    DATETIME2 (7)   NULL,
    [opportunity_start_date]  DATE            NULL,
    [last_modified_date]      DATETIME2 (7)   NULL,
    [period_date]             DATE            NULL,
    [pipeline_stage]          NVARCHAR (MAX)  NULL,
    [pipeline_stage_order]    INT             NULL,
    [pipeline_stage_movement] VARCHAR (27)    NOT NULL,
    [days_in_stage]           INT             NULL,
    [tcv_or_est_margin]       DECIMAL (19, 4) NULL,
    [th_tcv_or_est_margin]    DECIMAL (24, 9) NULL
);
GO

