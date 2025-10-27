CREATE TABLE [raw].[sales_type] (
    [scd_key]         NVARCHAR (50) NOT NULL,
    [new_salestypeid] NVARCHAR (50) NOT NULL,
    [new_name]        VARCHAR (29)  NULL,
    [modifiedon]      DATE          NOT NULL,
    [loaded_at]       DATETIME      NOT NULL,
    [rn]              TINYINT       NOT NULL
);
GO

