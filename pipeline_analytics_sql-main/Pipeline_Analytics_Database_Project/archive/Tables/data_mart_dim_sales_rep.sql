CREATE TABLE [archive].[data_mart_dim_sales_rep] (
    [sales_rep_key]       VARCHAR (255) NOT NULL,
    [sales_rep_email]     VARCHAR (255) NULL,
    [sales_rep_name]      VARCHAR (255) NULL,
    [sales_rep_manager]   VARCHAR (255) NULL,
    [sales_rep_team]      VARCHAR (255) NULL,
    [sales_rep_join_date] DATE          NULL,
    [sales_rep_dim_1]     VARCHAR (255) NULL,
    [sales_rep_dim_2]     VARCHAR (255) NULL,
    [sales_rep_dim_3]     VARCHAR (255) NULL,
    [sales_rep_dim_4]     VARCHAR (255) NULL,
    [sales_rep_dim_5]     VARCHAR (255) NULL
);
GO

