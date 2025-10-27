CREATE TABLE [ssot].[stage_mapping] (
    [deal_stage_name]      NVARCHAR (MAX) NOT NULL,
    [Pipeline_Stage]       NVARCHAR (MAX) NOT NULL,
    [is_closed]            NVARCHAR (MAX) NOT NULL,
    [is_closed_won]        NVARCHAR (MAX) NOT NULL,
    [pipeline_stage_order] NVARCHAR (MAX) NOT NULL,
    [Forecast_Category]    NVARCHAR (MAX) NOT NULL
);
GO

