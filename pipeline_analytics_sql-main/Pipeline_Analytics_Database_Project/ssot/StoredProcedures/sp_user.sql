CREATE PROCEDURE [ssot].[sp_user]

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
        DROP TABLE if Exists [ssot].[temp_user]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    WITH

    latest_users AS (

        SELECT
            *
            , ROW_NUMBER()OVER(PARTITION BY systemuserid ORDER BY loaded_at DESC) AS rank_order

        FROM [raw].[user]

    )

    , latest_teams AS (

        SELECT
            *
            , ROW_NUMBER()OVER(PARTITION BY teamid ORDER BY loaded_at DESC) AS rank_order

        FROM [raw].[team]

    )

    , latest_records AS (

        SELECT
            *
            , ROW_NUMBER()OVER(PARTITION BY teamid, systemuserid  ORDER BY teamid, loaded_at DESC) AS rank_order

        FROM [raw].[team_membership]

    )

    , user_details AS (

        SELECT
            u.systemuserid                                                                      AS user_id
            , u.createdon
            , COALESCE(NULLIF(u.fullname,''), 'Blank')                                          AS fullname
            , COALESCE(u.internalemailaddress, 'Blank')                                         AS user_email
            , COALESCE(t.name, 'Blank')                                                         AS team_name
            ,  CONVERT(VARCHAR(32), HASHBYTES('MD5', CAST(u.systemuserid AS NVARCHAR(MAX))), 2) AS user_key
            , CAST(u.loaded_at AS DATETIME2)                                                    AS refreshed_at

        FROM latest_users AS u
        LEFT JOIN latest_records tm
            ON tm.systemuserid = u.systemuserid
            AND tm.rank_order = 1
        LEFT JOIN latest_teams t
            ON t.teamid = tm.teamid
            AND t.rank_order = 1
        WHERE
            t.name NOT IN ('eacs')
            AND t.name NOT LIKE '%-%'
            AND u.rank_order = 1

    )

    , missing_users AS (

        SELECT
            u.systemuserid                                                                      AS user_id
            , u.createdon
            , COALESCE(NULLIF(u.fullname,''), 'Blank')                                          AS fullname
            , COALESCE(u.internalemailaddress, 'Blank')                                         AS user_email
            , COALESCE(t.name, 'Blank')                                                         AS team_name
            , CONVERT(NVARCHAR(32), HASHBYTES('MD5', CAST(u.systemuserid AS NVARCHAR(MAX))), 2) AS user_key
            , CAST(u.loaded_at AS DATETIME2)                                                    AS refreshed_at

        FROM latest_users AS u
        LEFT JOIN latest_records tm
            ON tm.systemuserid = u.systemuserid
            AND tm.rank_order = 1
        LEFT JOIN latest_teams t
            ON t.teamid = tm.teamid
            AND t.rank_order = 1
        WHERE
            t.name IN ('eacs')
            AND t.name NOT LIKE '%-%'
            AND u.rank_order = 1

    )

    , final_user AS (

        SELECT
            user_id
            , createdon
            , fullname
            , user_email
            , team_name
            , user_key
            , refreshed_at
            
        FROM user_details

        UNION ALL

        SELECT
            user_id
            , createdon
            , fullname
            , user_email
            , team_name
            , user_key
            , refreshed_at

        FROM missing_users
        WHERE user_id NOT IN (
                SELECT user_id FROM user_details
        )
    )

    , distinct_sales_reps AS (
        
            SELECT
            sale_rep_id
        FROM [ssot].opportunity

        UNION ALL

        SELECT
            telemarketer_id AS sale_rep_id
        FROM [ssot].opportunity

        UNION ALL

        SELECT
            sme_id AS sale_rep_id
        FROM [ssot].opportunity

    )


    SELECT 
        *
    INTO [ssot].[temp_user]
    FROM final_user
    WHERE
        user_id IN (
                SELECT
                DISTINCT sale_rep_id
            FROM distinct_sales_reps
        )
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[user]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
    * INTO [ssot].[user]
    FROM [ssot].[temp_user]
    ;

    DROP TABLE [ssot].[temp_user]
    ;

END;
GO

