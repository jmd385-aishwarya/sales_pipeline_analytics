CREATE TABLE [ssot].[pipeline_stage_history] (
    [opportunity_key]        NVARCHAR (32)   NULL,
    [sales_rep_key]          NVARCHAR (32)   NULL,
    [account_key]            NVARCHAR (32)   NULL,
    [pipeline_stage]         NVARCHAR (MAX)  NULL,
    [pipeline_stage_order]   INT             NULL,
    [opportunity_close_date] DATETIME2 (7)   NULL,
    [estimated_close_date]   DATETIME2 (7)   NULL,
    [opportunity_start_date] DATE            NULL,
    [tcv_or_est_margin]      DECIMAL (19, 4) NULL,
    [stage_entered_date]     DATETIME2 (7)   NULL,
    [is_closed]              INT             NULL,
    [is_closed_won]          INT             NULL,
    [last_modified_date]     DATETIME2 (7)   NULL,
    [stage_left_date]        DATETIME2 (7)   NULL,
    [days_in_stage]          INT             NULL
);
GO

