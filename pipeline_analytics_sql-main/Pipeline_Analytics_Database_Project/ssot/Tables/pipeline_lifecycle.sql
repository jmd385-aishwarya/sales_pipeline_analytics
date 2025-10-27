CREATE TABLE [ssot].[pipeline_lifecycle] (
    [period_start]          DATE            NULL,
    [period_end]            DATE            NULL,
    [opportunity_key]       NVARCHAR (32)   NULL,
    [account_key]           NVARCHAR (32)   NULL,
    [sales_rep_key]         NVARCHAR (32)   NULL,
    [type]                  VARCHAR (7)     NOT NULL,
    [is_closed]             INT             NULL,
    [is_closed_won]         INT             NULL,
    [amount]                DECIMAL (19, 4) NULL,
    [close_date]            DATETIME2 (7)   NULL,
    [refreshed_at]          DATETIME2 (7)   NULL,
    [prev_amount]           DECIMAL (19, 4) NULL,
    [prev_is_closed]        INT             NULL,
    [prev_is_closed_won]    INT             NULL,
    [prev_close_date]       DATETIME2 (7)   NULL,
    [exists_in_prev_period] INT             NOT NULL,
    [delta_amt]             DECIMAL (20, 4) NULL,
    [flag_new_pipeline]     INT             NOT NULL,
    [flag_closed_won]       INT             NOT NULL,
    [flag_closed_lost]      INT             NOT NULL,
    [flag_amt_inc]          INT             NOT NULL,
    [flag_amt_dec]          INT             NOT NULL
);
GO

