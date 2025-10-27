CREATE TABLE [datamart].[dim_telemarketer] (
    [user_id]      NVARCHAR (50)  NOT NULL,
    [createdon]    DATETIME2 (7)  NULL,
    [fullname]     VARCHAR (44)   NULL,
    [user_email]   VARCHAR (38)   NULL,
    [team_name]    NVARCHAR (100) NULL,
    [user_key]     NVARCHAR (32)  NULL,
    [refreshed_at] DATETIME2 (7)  NULL,
    [rank_order]   BIGINT         NULL
);
GO

