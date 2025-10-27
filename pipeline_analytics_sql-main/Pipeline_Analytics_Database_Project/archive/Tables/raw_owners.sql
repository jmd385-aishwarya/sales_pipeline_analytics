CREATE TABLE [archive].[raw_owners] (
    [owner_id]    BIGINT         NOT NULL,
    [user_id]     BIGINT         NULL,
    [owner_email] NVARCHAR (MAX) NULL,
    [full_name]   NVARCHAR (MAX) NULL,
    [loaded_from] NVARCHAR (MAX) NULL,
    [loaded_at]   NVARCHAR (MAX) NULL,
    [archived]    NVARCHAR (MAX) NULL,
    [created_at]  NVARCHAR (MAX) NULL,
    [updated_at]  NVARCHAR (MAX) NULL
);
GO

