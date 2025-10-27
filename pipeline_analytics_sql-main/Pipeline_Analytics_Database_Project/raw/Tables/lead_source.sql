CREATE TABLE [raw].[lead_source] (
    [scd_key]          NVARCHAR (50) NOT NULL,
    [new_leadsourceid] NVARCHAR (50) NOT NULL,
    [new_name]         VARCHAR (27)  NULL,
    [modifiedon]       DATETIME2 (7) NOT NULL,
    [loaded_at]        NVARCHAR (50) NOT NULL,
    [rn]               TINYINT       NOT NULL
);
GO

