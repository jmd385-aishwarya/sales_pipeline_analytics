CREATE TABLE [ssot].[target] (
    [Business_Unit]     VARCHAR (11)    NULL,
    [Full_Name]         VARCHAR (44)    NULL,
    [Year]              SMALLINT        NOT NULL,
    [Month]             NVARCHAR (50)   NOT NULL,
    [Value]             DECIMAL (38, 4) NULL,
    [user_key]          NVARCHAR (32)   NULL,
    [target_start_date] DATE            NULL,
    [target_end_date]   DATE            NULL,
    [target_key]        VARCHAR (MAX)   NULL,
    [Quarter]           VARCHAR (2)     NULL,
    [quarterly_value]   DECIMAL (38, 4) NULL,
    [months_in_quarter] INT             NULL,
    [yearly_value]      DECIMAL (38, 4) NULL,
    [months_in_year]    INT             NULL
);
GO

