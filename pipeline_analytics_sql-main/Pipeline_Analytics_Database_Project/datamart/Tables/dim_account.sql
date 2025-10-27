CREATE TABLE [datamart].[dim_account] (
    [account_id]              UNIQUEIDENTIFIER NULL,
    [account_name]            VARCHAR (37)     NULL,
    [account_type]            VARCHAR (37)     NULL,
    [sales_rep_id]            UNIQUEIDENTIFIER NULL,
    [account_city]            VARCHAR (29)     NULL,
    [account_country]         VARCHAR (32)     NULL,
    [industry_code]           INT              NULL,
    [account_source]          NVARCHAR (50)    NULL,
    [state_code]              INT              NULL,
    [company_registration_no] INT              NULL,
    [number_of_employees]     INT              NULL,
    [account_key]             VARCHAR (MAX)    NULL,
    [sales_rep_key]           NVARCHAR (32)    NULL,
    [refreshed_at]            DATETIME2 (7)    NULL,
    [rn]                      BIGINT           NULL
);
GO

