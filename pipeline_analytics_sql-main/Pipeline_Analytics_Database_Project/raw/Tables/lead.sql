CREATE TABLE [raw].[lead] (
    [scd_key]                 NVARCHAR (50)  NOT NULL,
    [createdby]               NVARCHAR (50)  NOT NULL,
    [createdon]               DATETIME2 (7)  NULL,
    [crfe8_leadprocessstage]  NVARCHAR (50)  NOT NULL,
    [customerid]              NVARCHAR (50)  NOT NULL,
    [activestage]             NVARCHAR (50)  NOT NULL,
    [companyname]             VARCHAR (42)   NULL,
    [leadid]                  NVARCHAR (MAX) NOT NULL,
    [leadsourcecode]          NVARCHAR (MAX) NULL,
    [msdyn_predictivescoreid] NVARCHAR (MAX) NOT NULL,
    [ownerid]                 NVARCHAR (MAX) NOT NULL,
    [new_leadsource2]         NVARCHAR (MAX) NOT NULL,
    [description]             NVARCHAR (MAX) NOT NULL,
    [fullname]                VARCHAR (39)   NULL,
    [subject]                 NVARCHAR (MAX) NOT NULL,
    [modifiedon]              DATETIME2 (7)  NULL,
    [loaded_at]               DATETIME2 (7)  NULL,
    [rn]                      TINYINT        NOT NULL
);
GO

