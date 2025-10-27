CREATE TABLE [archive].[data_mart_fact_sales_pipeline] (
    [opportunity_line_key]         VARCHAR (255) NULL,
    [opportunity_key]              VARCHAR (255) NOT NULL,
    [lead_key]                     VARCHAR (255) NULL,
    [sales_rep_key]                VARCHAR (255) NULL,
    [account_key]                  VARCHAR (255) NULL,
    [product_key]                  VARCHAR (255) NULL,
    [close_date]                   DATE          NULL,
    [is_close_date_in_past]        VARCHAR (5)   NOT NULL,
    [is_closed]                    BIT           NULL,
    [is_closed_won]                BIT           NULL,
    [pipeline_stage_order]         INT           NULL,
    [pipeline_stage]               VARCHAR (255) NULL,
    [is_lead_or_opportunity]       VARCHAR (255) NULL,
    [last_activity_date]           DATE          NULL,
    [last_stage_change_date]       DATE          NULL,
    [days_since_last_activity]     INT           NULL,
    [days_since_last_stage_change] INT           NULL,
    [sales_cycle_days]             INT           NULL,
    [forecast_category]            VARCHAR (255) NULL,
    [amount]                       FLOAT (53)    NULL,
    [weighted_amount]              FLOAT (53)    NULL,
    [data_loaded_at]               DATETIME      NOT NULL
);
GO

