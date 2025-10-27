CREATE PROCEDURE [ssot].[sp_lead]

AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 
            1
        FROM sys.schemas
        WHERE name = N'ssot'
    )
    BEGIN
        EXEC('CREATE SCHEMA [ssot]')
    END
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[temp_lead]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    WITH

    latest_records AS (

        SELECT
            *
            , ROW_NUMBER()OVER(PARTITION BY leadid ORDER BY loaded_at DESC)         AS rank_order

        FROM [raw].[lead]

    )

    , latest_leadsource AS (

        SELECT
            *
            , ROW_NUMBER()OVER(PARTITION BY new_leadsourceid ORDER BY loaded_at DESC) AS rank_order

        FROM [raw].[lead_source]

    )

    , lead_details AS (

        SELECT
            r.leadid                                                                        AS lead_id
            , r.fullname                                                                    AS lead_name
            , r.companyname                                                                 AS company_name
            , l.new_name                                                                    AS lead_source
            , ls.lead_category
            , ls.lead_tier
            , r.subject
            , r.ownerid                                                                     AS sales_rep_id
            , r.createdon                                                                   AS lead_created_date
            , r.loaded_at                                                                   AS refreshed_at
            , CONVERT(VARCHAR(32), HASHBYTES('MD5', CAST(r.leadid AS NVARCHAR(MAX))), 2)    AS lead_key
            
        FROM latest_records r
        LEFT JOIN latest_leadsource l
            ON CAST(l.new_leadsourceid AS NVARCHAR(36)) = CAST(r.new_leadsource2 AS NVARCHAR(36))
            AND l.rank_order = 1
        LEFT JOIN [raw].[lead_category_mapping] ls 
            ON ls.lead_source = l.new_name
        WHERE r.rank_order = 1

    )

    SELECT 
        *
    INTO [ssot].[temp_lead]
    FROM lead_details
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[lead]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        * 
    INTO [ssot].[lead]
    FROM [ssot].[temp_lead]
    ;

    DROP TABLE [ssot].[temp_lead]
    ;

END;
GO

