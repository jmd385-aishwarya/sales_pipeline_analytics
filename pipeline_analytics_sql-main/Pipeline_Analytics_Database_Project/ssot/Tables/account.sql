CREATE TABLE [ssot].[account] (
    [account_id]              NVARCHAR (MAX) NOT NULL,
    [account_name]            VARCHAR (37)   NULL,
    [account_type]            VARCHAR (37)   NULL,
    [sales_rep_id]            NVARCHAR (MAX) NOT NULL,
    [account_city]            VARCHAR (29)   NULL,
    [account_country]         VARCHAR (32)   NULL,
    [industry_code]           INT            NULL,
    [account_source]          NVARCHAR (50)  NULL,
    [state_code]              INT            NULL,
    [company_registration_no] INT            NULL,
    [number_of_employees]     INT            NULL,
    [account_key]             VARCHAR (32)   NULL,
    [sales_rep_key]           VARCHAR (32)   NULL,
    [refreshed_at]            DATETIME2 (7)  NULL
);
GO

