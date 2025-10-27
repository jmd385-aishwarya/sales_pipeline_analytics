CREATE TABLE [raw].[account_type] (
    [scd_key]           NVARCHAR (50) NOT NULL,
    [new_accounttypeid] NVARCHAR (50) NOT NULL,
    [new_name]          VARCHAR (37)  NULL,
    [modifiedon]        DATETIME2 (7) NULL,
    [loaded_at]         DATETIME2 (7) NULL,
    [rn]                TINYINT       NOT NULL
);
GO

