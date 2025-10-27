CREATE TABLE [raw].[team_membership] (
    [scd_key]          NVARCHAR (50) NOT NULL,
    [systemuserid]     NVARCHAR (50) NOT NULL,
    [teamid]           NVARCHAR (50) NOT NULL,
    [teammembershipid] NVARCHAR (50) NOT NULL,
    [loaded_at]        DATETIME2 (7) NULL,
    [rn]               TINYINT       NOT NULL
);
GO

