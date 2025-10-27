CREATE TABLE [raw].[target] (
    [Business_Unit]     VARCHAR (3)    NULL,
    [Full_Name]         VARCHAR (44)   NULL,
    [Year]              SMALLINT       NOT NULL,
    [Month]             NVARCHAR (50)  NOT NULL,
    [Value]             FLOAT (53)     NOT NULL,
    [user_key]          NVARCHAR (50)  NULL,
    [target_start_date] DATE           NOT NULL,
    [target_end_date]   DATE           NOT NULL,
    [target_key]        NVARCHAR (50)  NOT NULL,
    [Quarter]           NVARCHAR (MAX) NOT NULL,
    [quarterly_value]   FLOAT (53)     NOT NULL,
    [months_in_quarter] TINYINT        NOT NULL,
    [yearly_value]      FLOAT (53)     NOT NULL,
    [months_in_year]    TINYINT        NOT NULL
);
GO

