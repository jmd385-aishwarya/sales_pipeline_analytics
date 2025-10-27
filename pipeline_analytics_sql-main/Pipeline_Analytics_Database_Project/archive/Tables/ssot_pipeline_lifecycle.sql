CREATE TABLE [archive].[ssot_pipeline_lifecycle] (
    [period_start]          DATE            NULL,
    [period_end]            DATE            NULL,
    [opportunity_key]       VARCHAR (255)   NULL,
    [account_key]           VARCHAR (255)   NULL,
    [sales_rep_key]         VARCHAR (255)   NULL,
    [is_closed]             BIT             NULL,
    [is_closed_won]         BIT             NULL,
    [amount]                DECIMAL (18, 2) NULL,
    [close_date]            DATE            NULL,
    [prev_amount]           DECIMAL (18, 2) NULL,
    [prev_is_closed]        INT             NULL,
    [prev_is_closed_won]    INT             NULL,
    [prev_close_date]       DATE            NULL,
    [exists_in_prev_period] INT             NOT NULL,
    [delta_amount]          DECIMAL (19, 2) NULL,
    [flag_new_pipeline]     INT             NOT NULL,
    [flag_closed_won]       INT             NOT NULL,
    [flag_closed_lost]      INT             NOT NULL,
    [flag_increased]        INT             NOT NULL,
    [flag_decreased]        INT             NOT NULL
);
GO

