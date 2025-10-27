CREATE TABLE [raw].[user] (
    [scd_key]              NVARCHAR (50) NOT NULL,
    [systemuserid]         NVARCHAR (50) NOT NULL,
    [lastname]             VARCHAR (34)  NULL,
    [businessunitid]       NVARCHAR (50) NOT NULL,
    [createdon]            DATETIME2 (7) NULL,
    [firstname]            VARCHAR (35)  NULL,
    [fullname]             VARCHAR (44)  NOT NULL,
    [internalemailaddress] VARCHAR (38)  NULL,
    [modifiedon]           DATETIME2 (7) NULL,
    [loaded_at]            DATETIME2 (7) NULL,
    [rn]                   TINYINT       NOT NULL
);
GO

