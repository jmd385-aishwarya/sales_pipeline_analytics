CREATE PROCEDURE [ssot].[sp_opportunity]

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
        DROP TABLE if Exists [ssot].[temp_opportunity_p1]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[temp_opportunity_p2]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[temp_opportunity_p3]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    WITH

    latest_records AS (

        SELECT
            *
            , ROW_NUMBER()OVER(PARTITION BY opportunityid ORDER BY loaded_at DESC)      AS rank_order

        FROM [raw].[opportunity]

    )

    , latest_leadsource AS (

        SELECT
            *
            , ROW_NUMBER()OVER(PARTITION BY new_leadsourceid ORDER BY loaded_at DESC)    AS rank_order

        FROM [raw].[lead_source]

    )

    , latest_forcast AS (

        SELECT
            *
            , ROW_NUMBER()OVER(PARTITION BY new_forcastid ORDER BY loaded_at DESC)      AS rank_order

        FROM [raw].[forcast]

    )

    , latest_salestype AS (

        SELECT
            *
            , ROW_NUMBER()OVER(PARTITION BY new_salestypeid ORDER BY loaded_at DESC)     AS rank_order

        FROM [raw].[sales_type]

    )

    , audit_records AS (

        SELECT
            *
            ,ROW_NUMBER()OVER(PARTITION BY opportunityid, modifiedon ORDER BY loaded_at) AS rank_order

        FROM [raw].[audit_opportunity]

    )

    , clean_audit AS (

        SELECT
            opportunityid
            , modifiedon
            , loaded_at
            , rank_order
            , is_deleted
            , created_by

            -- STRING FIELDS
            , NULLIF(TRIM(new_testrenewabletype), 'BLANK')          AS new_testrenewabletype
            , NULLIF(TRIM(statuscode), 'BLANK')                     AS statuscode
            , NULLIF(TRIM(statecode), 'BLANK')                      AS statecode
            , NULLIF(TRIM(activestage), 'BLANK')                    AS activestage
            , NULLIF(TRIM(new_forcast), 'BLANK')                    AS new_forcast
            , NULLIF(TRIM(sme),'BLANK')                             AS sme
            ,COALESCE(
                        LAST_VALUE(
                            NULLIF(TRIM(crfe8_opportunitytype), 'BLANK')
                ) OVER (
                            PARTITION BY opportunityid
                    ORDER BY modifiedon
                    ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
                ),
                MAX(
                            NULLIF(TRIM(crfe8_opportunitytype), 'BLANK')
                ) OVER (
                            PARTITION BY opportunityid
                )
            )                                                       AS crfe8_opportunitytype
            , NULLIF(TRIM(new_salestype), 'BLANK')                  AS new_salestype
            , NULLIF(TRIM(dealtype), 'BLANK')                       AS dealtype

            -- NUMERIC FIELDS
            , CASE
                WHEN TRIM(new_actualmargin) ='BLANK' OR LEN(TRIM(new_actualmargin)) = 0
                    THEN 0
                ELSE CAST(TRIM(new_actualmargin) AS DECIMAL(18,4))
            END                                                   AS new_actualmargin
            , CASE
                WHEN TRIM(new_estmargin) ='BLANK' OR LEN(TRIM(new_estmargin)) = 0
                    THEN 0
                ELSE CAST(TRIM(new_estmargin) AS DECIMAL(18,4))
            END                                                   AS new_estmargin 
            , CASE
                WHEN TRIM(new_softwaremargin) ='BLANK' OR LEN(TRIM(new_softwaremargin)) = 0
                    THEN 0
                ELSE CAST(TRIM(new_softwaremargin) AS DECIMAL(18,4))
            END                                                   AS new_softwaremargin
            , CASE
                WHEN TRIM(new_hardwareportion) ='BLANK' OR LEN(TRIM(new_hardwareportion)) = 0
                    THEN 0
                ELSE CAST(TRIM(new_hardwareportion) AS DECIMAL(18,4))
            END                                                   AS new_hardwareportion
            , CASE
                WHEN TRIM(crfe8_totalcontractvalue) ='BLANK' OR LEN(TRIM(crfe8_totalcontractvalue)) = 0
                    THEN 0
                ELSE CAST(TRIM(crfe8_totalcontractvalue) AS DECIMAL(18,4))
            END                                                   AS crfe8_totalcontractvalue
            , CASE
                WHEN TRIM(mrr) ='BLANK' OR LEN(TRIM(mrr)) = 0
                    THEN 0
                ELSE CAST(TRIM(mrr) AS DECIMAL(18,4))
            END                                                   AS mrr
            , CASE
                WHEN TRIM(crfe8_cashmrr) ='BLANK' OR LEN(TRIM(crfe8_cashmrr)) = 0
                    THEN 0
                ELSE CAST(TRIM(crfe8_cashmrr) AS DECIMAL(18,4))
            END                                                   AS crfe8_cashmrr
            , CASE
                WHEN TRIM(newaccountedmrr) ='BLANK' OR LEN(TRIM(newaccountedmrr)) = 0
                    THEN 0
                ELSE CAST(TRIM(newaccountedmrr) AS DECIMAL(18,4))
            END                                                   AS newaccountedmrr
            , CASE
                WHEN TRIM(currentaccountedmrr) ='BLANK' OR LEN(TRIM(currentaccountedmrr)) = 0
                    THEN 0
                ELSE CAST(TRIM(currentaccountedmrr) AS DECIMAL(18,4))
            END                                                   AS currentaccountedmrr
            , CASE
                WHEN TRIM(crfe8_currentcashmrr) ='BLANK' OR LEN(TRIM(crfe8_currentcashmrr)) = 0
                    THEN 0
                ELSE CAST(TRIM(crfe8_currentcashmrr) AS DECIMAL(18,4))
            END                                                   AS crfe8_currentcashmrr
            , CASE
                WHEN TRIM(estimatedvalue) ='BLANK' OR LEN(TRIM(estimatedvalue)) = 0
                    THEN 0
                ELSE CAST(TRIM(estimatedvalue) AS DECIMAL(18,4))
            END                                                   AS estimatedvalue
            , CASE
                WHEN TRIM(actualvalue) ='BLANK' OR LEN(TRIM(actualvalue)) = 0
                    THEN 0
                ELSE CAST(TRIM(actualvalue) AS DECIMAL(18,4))
            END                                                   AS actualvalue
            , CASE
                WHEN TRIM(tcvremaining) ='BLANK' OR LEN(TRIM(tcvremaining)) = 0
                    THEN 0
                ELSE CAST(TRIM(tcvremaining) AS DECIMAL(18,4))
            END                                                   AS tcvremaining
            , CASE
                WHEN TRIM(closeprobability) ='BLANK' OR LEN(TRIM(closeprobability)) = 0
                    THEN 0
                ELSE CAST(TRIM(closeprobability) AS DECIMAL(18,4))
            END                                                   AS closeprobability
            , CASE
                WHEN TRIM(smerate) ='BLANK' OR LEN(TRIM(smerate)) = 0
                    THEN 0
                ELSE CAST(TRIM(smerate) AS DECIMAL(18,4))
            END                                                   AS smerate
            , CASE
                WHEN TRIM(estimatedclosedate) ='BLANK' OR LEN(TRIM(estimatedclosedate)) = 0
                    THEN '1900-01-01'
                ELSE CAST(TRIM(estimatedclosedate) AS DATETIME2)
            END                                                   AS estimatedclosedate

        FROM audit_records

    )

    , opp_with_keys AS (

        SELECT
            o.opportunityid                                             AS opportunity_id
            , o.originatingleadid                                       AS lead_id
            , o.parentaccountid                                         AS account_id
            , a.created_by
            , o.ownerid                                                 AS sale_rep_id
            , o.sme                                                     AS sme_id
            , o.name                                                    AS opportunity_name
            , o.new_opprefnum                                           AS opportunity_number
            , NULLIF(a.new_testrenewabletype,'')                        AS opportunity_type
            , o.createdon                                               AS opportunity_created_at
            , a.estimatedclosedate                                      AS estimated_close_date
            , CAST(o.actualclosedate AS DATETIME2)                      AS opportunity_close_date
            , a.closeprobability                                        AS chance_of_closing
            , a.statuscode                                              AS close_reason
            , a.statecode                                               AS state_code
            , a.activestage                                             AS active_stage
            , a.crfe8_opportunitytype                                   AS business_unit
            , a.is_deleted
            , o.smerate                                                 AS sme_rate
            , NULLIF(a.dealtype,'')                                     AS deal_type
            , f.new_name                                                AS forecast_category
            , st.new_name                                               AS sales_type
            , l.new_name                                                AS lead_source
            , ls.lead_category
            , ls.lead_tier

            -- CASE expressions for numeric fields
            , COALESCE(a.new_actualmargin, 0)                           AS actual_margin
            , COALESCE(a.new_estmargin, 0)                              AS estimated_margin
            , COALESCE(a.new_softwaremargin, 0)                         AS software_margin
            , COALESCE(a.new_hardwareportion, 0)                        AS hardware_margin
            , COALESCE(a.crfe8_totalcontractvalue, 0)                   AS tcv
            , a.crfe8_totalcontractvalue - COALESCE(a.tcvremaining, 0)  AS net_tcv
            , CASE
                WHEN LOWER(a.statecode) = 'open' THEN a.new_estmargin
                ELSE a.new_actualmargin
            END                                                       AS net_margin

            -- Need to be confirmed
            , CASE
                WHEN UPPER(a.crfe8_opportunitytype) = 'BU3'
                    THEN COALESCE(o.newaccountedmrr, 0) - COALESCE(a.currentaccountedmrr, 0)
                WHEN UPPER(a.crfe8_opportunitytype) = 'BU1'
                    THEN COALESCE(a.crfe8_cashmrr, 0) - COALESCE(a.crfe8_currentcashmrr,0)
                ELSE COALESCE(a.mrr, 0)
            END                                                       AS mrr

            , COALESCE(a.estimatedvalue, 0)                             AS estimated_amount
            , COALESCE(a.actualvalue, 0)                                AS amount
            , COALESCE(a.tcvremaining, 0)                               AS tcv_remaining

            , CASE
                WHEN a.crfe8_opportunitytype IS NULL AND LOWER(a.statecode) = 'open'
                    THEN COALESCE(a.new_estmargin, a.crfe8_totalcontractvalue - COALESCE(a.tcvremaining, 0))
                WHEN a.crfe8_opportunitytype IS NULL AND LOWER(a.statecode) <> 'open'
                    THEN COALESCE(a.new_actualmargin, a.crfe8_totalcontractvalue - COALESCE(a.tcvremaining, 0))
                WHEN UPPER(a.crfe8_opportunitytype) = 'IT' AND LOWER(a.statecode) = 'open'
                    THEN a.new_estmargin
                WHEN UPPER(a.crfe8_opportunitytype) = 'IT' AND LOWER(a.statecode) <> 'open'
                    THEN a.new_actualmargin
                ELSE a.crfe8_totalcontractvalue - COALESCE(a.tcvremaining, 0) --For Print/Comms
            END                                                         AS tcv_or_est_margin

            , CASE
                WHEN a.crfe8_opportunitytype IS NULL AND LOWER(a.statecode) = 'open'
                    THEN COALESCE(o.new_estmargin, o.crfe8_totalcontractvalue - COALESCE(o.tcvremaining, 0))
                WHEN a.crfe8_opportunitytype IS NULL AND LOWER(a.statecode) <> 'open'
                    THEN COALESCE(o.new_actualmargin, o.crfe8_totalcontractvalue - COALESCE(o.tcvremaining, 0))
                WHEN UPPER(a.crfe8_opportunitytype) = 'IT' AND LOWER(a.statecode) = 'open'
                    THEN o.new_estmargin
                WHEN UPPER(a.crfe8_opportunitytype) = 'IT' AND LOWER(a.statecode) <> 'open'
                    THEN o.new_actualmargin
                ELSE o.crfe8_totalcontractvalue - COALESCE(o.tcvremaining, 0) --For Print/Comms
            END                                                         AS active_tcv_or_est_margin 

            , 'GBP'                                                     AS currency

            -- Compute hash keys
            , CONVERT(NVARCHAR(32), HASHBYTES('MD5', CONCAT(CAST(o.opportunityid AS NVARCHAR(MAX)), '|', CAST(a.modifiedon AS NVARCHAR(MAX)))), 2)      AS opp_hist_key
            , CONVERT(NVARCHAR(32), HASHBYTES('MD5', CAST(o.parentaccountid AS NVARCHAR(MAX))), 2)                                                      AS account_key
            , CONVERT(NVARCHAR(32), HASHBYTES('MD5', CAST(o.ownerid AS NVARCHAR(MAX))), 2)                                                              AS sales_rep_key
            , CONVERT(NVARCHAR(32), HASHBYTES('MD5', CAST(o.originatingleadid AS NVARCHAR(MAX))), 2)                                                    AS lead_key
            , CONVERT(NVARCHAR(32), HASHBYTES('MD5', CAST(o.opportunityid AS NVARCHAR(MAX))), 2)                                                        AS opportunity_key
            , CASE
                WHEN o.sme IS NOT NULL
                    THEN CONVERT(NVARCHAR(32), HASHBYTES('MD5', CAST(o.sme AS NVARCHAR(MAX))), 2)
                ELSE NULL
            END                                                                                                                                         AS sme_key
            , a.modifiedon                                                                                                                              AS last_modified_date
            , o.loaded_at                                                                                                                               AS refreshed_at
            , o.cherry                                                                                                                                  AS is_cherry 
            , o.telemarketer                                                                                                                            AS telemarketer_id 
            , CONVERT(NVARCHAR(32), HASHBYTES('MD5', CAST(o.telemarketer AS NVARCHAR(MAX))), 2)                                                         AS telemarketer_key

        FROM latest_records AS o
        LEFT JOIN clean_audit AS a
            ON o.opportunityid = a.opportunityid
        LEFT JOIN latest_leadsource l
            ON CAST(l.new_leadsourceid AS NVARCHAR(36)) = o.new_leadsource
            AND l.rank_order = 1
        LEFT JOIN latest_forcast f
            ON CAST(f.new_forcastid AS NVARCHAR(36)) = a.new_forcast
            AND f.rank_order = 1
        LEFT JOIN latest_salestype st
            ON CAST(st.new_salestypeid AS NVARCHAR(36)) = a.new_salestype
            AND st.rank_order = 1
        LEFT JOIN [raw].[lead_category_mapping] ls 
            ON ls.lead_source = l.new_name
        WHERE
            o.rank_order = 1
            AND a.rank_order = 1

    )

    SELECT 
        *
    INTO [ssot].[temp_opportunity_p1]
    FROM opp_with_keys
    ;

    WITH

    opp_data AS (

        SELECT
            opportunity_id
            , state_code
            , MAX(last_modified_date)OVER(PARTITION BY opportunity_id)                          AS max_date
            , MIN(last_modified_date)OVER(PARTITION BY opportunity_id, state_code)              AS min_state_date
            , last_modified_date

        FROM [ssot].[temp_opportunity_p1]
    )

    , filtered_records AS (

        SELECT
            DISTINCT opportunity_id
            , MIN(last_modified_date)OVER(PARTITION BY opportunity_id)                          AS start_date
            , MAX(last_modified_date)OVER(PARTITION BY opportunity_id)                          AS end_date

        FROM opp_data
        WHERE (
                    LOWER(state_code) <> 'open'
                AND last_modified_date = max_date
            ) OR
            (
                    LOWER(state_code) <> 'open'
                AND last_modified_date = min_state_date
            )
    )

    , joined AS (

        SELECT
            o.*
            , CASE
                WHEN o.last_modified_date = f1.end_date THEN f1.start_date
                ELSE o.last_modified_date
              END                                       AS updated_date

        FROM [ssot].[temp_opportunity_p1] AS o
        LEFT JOIN filtered_records AS f
            ON o.opportunity_id = f.opportunity_id
                AND o.last_modified_date >= f.start_date
                AND o.last_modified_date < f.end_date
        LEFT JOIN filtered_records AS f1
            ON o.opportunity_id = f1.opportunity_id
            AND o.last_modified_date = f1.end_date
        WHERE f.opportunity_id IS NULL

    )

    , prep AS (

        SELECT
            *
            , CASE
                WHEN LEAD(updated_date) OVER (PARTITION BY opportunity_id ORDER BY updated_date) IS NULL
                    THEN 1
                ELSE 0
            END                                      AS is_active

        FROM joined
    )

    , active_stage_opp AS (

        SELECT
            opportunity_key
            , state_code

        FROM prep
        WHERE is_active = 1

    )

    , final AS (

        SELECT

            opportunity_id
            , lead_id
            , account_id
            , created_by
            , sale_rep_id
            , sme_id
            , telemarketer_id
            , opportunity_name
            , opportunity_number
            , opportunity_type
            , opportunity_created_at
            , estimated_close_date
            , opportunity_close_date
            , chance_of_closing
            , close_reason

            , CASE
                WHEN LOWER(a.state_code) NOT IN ('won', 'lost') THEN 'Open'
                ELSE p.state_code
            END                                                 AS state_code

            , active_stage
            , business_unit
            , is_deleted
            , is_active
            , COALESCE(is_cherry, 0)                            AS is_cherry
            , deal_type
            , forecast_category
            , sales_type
            , lead_source
            , lead_category
            , lead_tier
            , actual_margin
            , estimated_margin
            , software_margin
            , hardware_margin
            , tcv
            , net_tcv
            , net_margin
            , mrr
            , estimated_amount
            , amount
            , tcv_remaining
            , tcv_or_est_margin
            , active_tcv_or_est_margin
            , sme_rate
            , currency
            , opp_hist_key
            , account_key
            , sales_rep_key
            , sme_key
            , lead_key
            , telemarketer_key
            , p.opportunity_key
            , updated_date                                     AS last_modified_date
            , refreshed_at
            , updated_date                                     AS valid_from
            , LEAD(updated_date) OVER (PARTITION BY opportunity_id ORDER BY updated_date) AS valid_to
            , CASE
                WHEN active_tcv_or_est_margin IS NULL
                OR (
                        LEAD(updated_date) OVER (PARTITION BY opportunity_id ORDER BY updated_date) IS NULL
                    AND tcv_or_est_margin IS NULL
                )
                    THEN 1
                ELSE 0
            END                                                   AS missing_active_tcv_or_est_margin

            , CASE
                WHEN CAST(opportunity_created_at AS DATE) > CAST(opportunity_close_date AS DATE)
                    THEN DATEADD(d,-1,CAST(opportunity_close_date AS DATE))
                ELSE CAST(opportunity_created_at AS DATE)
            END                                                  AS opportunity_start_date

            , CASE
                WHEN CAST(opportunity_created_at AS DATE) > CAST(opportunity_close_date AS DATE)
                    THEN 1
                ELSE DATEDIFF(d , CAST(opportunity_created_at AS DATE), CAST(opportunity_close_date AS DATE))
            END                                                  AS opportunity_duration_in_days

        FROM prep AS p
        LEFT JOIN active_stage_opp AS a
            ON p.opportunity_key = a.opportunity_key
        WHERE account_id IS NOT NULL

    )

    SELECT
        *
        , CASE
            WHEN LOWER(state_code) = 'open'
                THEN 0
            ELSE 1
        END                                           AS is_closed

        , CASE
            WHEN LOWER(state_code) = 'won'
                THEN 1
            ELSE 0
        END                                           AS is_closed_won
        , CASE
            WHEN LOWER(state_code) = 'won'
                THEN 'Won'
            WHEN business_unit = 'IT'
            AND active_stage IS NULL
                THEN forecast_category
            WHEN LOWER(active_stage) = 'awaiting decision' THEN 'Waiting Decision'
            ELSE active_stage
        END                                           AS pipeline_stage 
        , CASE
            WHEN business_unit = 'IT'
            AND active_stage IS NULL
                THEN forecast_category
            WHEN LOWER(active_stage) = 'awaiting decision' THEN 'Waiting Decision'
            ELSE active_stage
        END                                          AS actual_pipeline_stage

    INTO [ssot].[temp_opportunity_p2]
    FROM final
    ;

    with opp_p2 AS (

        SELECT
            *

        FROM [ssot].[temp_opportunity_p2]

    )

    , final AS (

        SELECT
            opportunity_id
            , lead_id
            , account_id
            , created_by
            , sale_rep_id
            , sme_id
            , telemarketer_id
            , opportunity_name
            , opportunity_number
            , opportunity_type
            , opportunity_created_at
            , estimated_close_date
            , opportunity_close_date
            , chance_of_closing
            , close_reason
            , state_code
            , active_stage
            , business_unit
            , is_deleted
            , is_active
            , is_cherry
            , deal_type
            , forecast_category
            , sales_type
            , lead_source
            , lead_category
            , lead_tier
            , actual_margin
            , estimated_margin
            , software_margin
            , hardware_margin
            , tcv
            , net_tcv
            , net_margin
            , mrr
            , estimated_amount
            , amount
            , tcv_remaining
            , tcv_or_est_margin
            , active_tcv_or_est_margin
            , sme_rate
            , currency
            , opp_hist_key
            , account_key
            , sales_rep_key
            , sme_key
            , lead_key
            , telemarketer_key
            , CONVERT(NVARCHAR(32), HASHBYTES('MD5', CONCAT(CAST(opportunity_id AS NVARCHAR(MAX)), '|', CAST(business_unit AS NVARCHAR(MAX)))), 2)  AS opportunity_key
            , last_modified_date
            , refreshed_at
            , valid_from
            , valid_to
            , missing_active_tcv_or_est_margin
            , opportunity_start_date
            , opportunity_duration_in_days
            , is_closed
            , is_closed_won
            , pipeline_stage
            , actual_pipeline_stage

        FROM opp_p2

        UNION ALL

        SELECT
            opportunity_id
            , lead_id
            , account_id
            , created_by
            , sale_rep_id
            , sme_id
            , telemarketer_id
            , opportunity_name
            , opportunity_number
            , opportunity_type
            , opportunity_created_at
            , estimated_close_date
            , opportunity_close_date
            , chance_of_closing
            , close_reason
            , state_code
            , active_stage
            , 'BU4' AS business_unit
            , is_deleted
            , is_active
            , is_cherry
            , deal_type
            , forecast_category
            , sales_type
            , lead_source
            , lead_category
            , lead_tier
            , actual_margin
            , estimated_margin
            , software_margin
            , hardware_margin
            , tcv
            , net_tcv
            , net_margin
            , mrr
            , estimated_amount
            , amount
            , tcv_remaining
            , tcv_or_est_margin
            , active_tcv_or_est_margin
            , sme_rate
            , currency
            , opp_hist_key
            , account_key
            , sales_rep_key
            , sme_key
            , lead_key
            , telemarketer_key
            , CONVERT(NVARCHAR(32), HASHBYTES('MD5', CONCAT(CAST(opportunity_id AS NVARCHAR(MAX)), '|', CAST('BU4' AS NVARCHAR(MAX)))), 2)  AS opportunity_key
            , last_modified_date
            , refreshed_at
            , valid_from
            , valid_to
            , missing_active_tcv_or_est_margin
            , opportunity_start_date
            , opportunity_duration_in_days
            , is_closed
            , is_closed_won
            , pipeline_stage
            , actual_pipeline_stage

        FROM opp_p2
        WHERE LOWER(business_unit) IN ('BU3', 'BU1')

    )

    SELECT
        *
    INTO [ssot].[temp_opportunity_p3]
    FROM final
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[opportunity]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        * 
    INTO [ssot].[opportunity]
    FROM [ssot].[temp_opportunity_p3]

    BEGIN TRY
        DROP TABLE if Exists [ssot].[temp_opportunity_p1]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[temp_opportunity_p2]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[temp_opportunity_p3]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

END;
GO

