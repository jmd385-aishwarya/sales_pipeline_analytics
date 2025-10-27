CREATE TABLE [raw].[team] (
    [scd_key]         NVARCHAR (50)  NOT NULL,
    [administratorid] NVARCHAR (50)  NOT NULL,
    [description]     NVARCHAR (150) NULL,
    [name]            NVARCHAR (100) NOT NULL,
    [teamid]          NVARCHAR (50)  NOT NULL,
    [teamtype]        TINYINT        NOT NULL,
    [modifiedon]      DATETIME2 (7)  NOT NULL,
    [loaded_at]       DATETIME2 (7)  NULL,
    [rn]              TINYINT        NOT NULL
);
GO

