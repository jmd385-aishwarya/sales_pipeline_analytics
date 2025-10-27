CREATE TABLE [raw].[forcast] (
    [scd_key]       NVARCHAR (50) NOT NULL,
    [new_forcastid] NVARCHAR (50) NOT NULL,
    [new_name]      VARCHAR (32)  NULL,
    [modifiedon]    NVARCHAR (50) NOT NULL,
    [loaded_at]     DATETIME2 (7) NULL,
    [rn]            TINYINT       NOT NULL
);
GO

