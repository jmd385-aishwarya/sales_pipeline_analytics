CREATE PROCEDURE [ssot].[sp_target]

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

    BEGIN TRY
        DROP TABLE if Exists [ssot].[temp_target]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    WITH
    user_details AS (

        SELECT 
            DISTINCT
            user_key
            , fullname

        FROM [ssot].[user]

    )

    , date_info AS (

        SELECT
            Business_Unit
            , Full_Name
            , [Year]
            , [Month]
            , CAST([Value] AS DECIMAL(18, 2))                                           AS Value
            , u.user_key
            , CONVERT(DATE, [Month] + ' 01, ' + CAST([Year] AS VARCHAR(4)))             AS target_start_date
            , EOMONTH(CONVERT(DATE, [Month] + ' 01, ' + CAST([Year] AS VARCHAR(4))))    AS target_end_date
            , CONVERT(
                    NVARCHAR(32),
                HASHBYTES(
                        'MD5',
                    CONCAT(
                                CAST(u.user_key AS NVARCHAR(MAX)),
                            '|',
                            CAST([Month] AS NVARCHAR(MAX)),
                            '|',
                            CAST([Year] AS NVARCHAR(MAX)),
                            '|',
                            CAST([Business_Unit] AS NVARCHAR(MAX))
                        )
                    ),
                2
            ) AS target_key
            , CASE
                WHEN [Month] IN ('Jan', 'Feb', 'Mar') THEN 'Q1'
                WHEN [Month] IN ('Apr', 'May', 'Jun') THEN 'Q2'
                WHEN [Month] IN ('Jul', 'Aug', 'Sep') THEN 'Q3'
                WHEN [Month] IN ('Oct', 'Nov', 'Dec') THEN 'Q4'
            END AS Quarter

        FROM [raw].[target] t 
        LEFT JOIN user_details u
            ON u.fullname = t.Full_Name

    )

    , quarterly_summary AS (

        SELECT
            [Year]
            , Quarter
            , Business_Unit
            , Full_Name
            , SUM([Value]) AS quarterly_value
            , COUNT(*) AS months_in_quarter

        FROM date_info
        GROUP BY [Year], Quarter, Business_Unit, Full_Name

    )
    
    , yearly_summary AS (

        SELECT
            [Year]
            , Business_Unit
            , Full_Name
            , SUM([Value]) AS yearly_value
            , COUNT(*) AS months_in_year

        FROM date_info
        GROUP BY [Year], Business_Unit, Full_Name

    )

    , create_target AS (

        SELECT
            d.*
            , q.quarterly_value
            , q.months_in_quarter
            , y.yearly_value
            , y.months_in_year

        FROM date_info d
        LEFT JOIN quarterly_summary q
            ON d.[Year] = q.[Year]
            AND d.Quarter = q.Quarter
            AND d.Business_Unit = q.Business_Unit
            AND d.Full_Name = q.Full_Name
        LEFT JOIN yearly_summary y
            ON d.[Year] = y.[Year]
            AND d.Business_Unit = y.Business_Unit
            AND d.Full_Name = y.Full_Name

    )

    , target_data AS (

        SELECT
            [Business_Unit]
            , [Full_Name]
            , [Year]
            , [Month]
            , CAST([Value] AS DECIMAL(19,4)) AS [Value]
            , [user_key]
            , [target_start_date]
            , [target_end_date]
            , [Quarter]
            , CAST([quarterly_value] AS DECIMAL(19,4)) AS [quarterly_value]
            , [months_in_quarter]
            , CAST([yearly_value] AS DECIMAL(19,4)) AS [yearly_value]
            , [months_in_year]
        FROM create_target

        UNION ALL

        SELECT
            'Print/Comms' AS [Business_Unit]
            , [Full_Name]
            , [Year]
            , [Month]
            , SUM(CAST([Value] AS DECIMAL(19,4))) AS [Value]
            , [user_key]
            , [target_start_date]
            , [target_end_date]
            , [Quarter]
            , SUM(CAST([quarterly_value] AS DECIMAL(19,4))) AS [quarterly_value]
            , [months_in_quarter]
            , SUM(CAST([yearly_value] AS DECIMAL(19,4))) AS [yearly_value]
            , [months_in_year]
        FROM create_target

        WHERE
            LOWER([Business_Unit]) IN ('BU3', 'BU1')

        GROUP BY
            [Full_Name]
            , [Year]
            , [Month]
            , [user_key]
            , [target_start_date]
            , [target_end_date]
            , [Quarter]
            , [months_in_quarter]
            , [months_in_year]
    )
    
    SELECT
        [Business_Unit]
        , [Full_Name]
        , [Year]
        , [Month]
        , [Value]
        , [user_key]
        , [target_start_date]
        , [target_end_date]
        , CONVERT(VARCHAR(MAX), HASHBYTES('SHA1', CONCAT([Business_Unit], '|', [Full_Name], '|', [Year], '|', [Month], '|', [Quarter])), 2) AS [target_key]
        , [Quarter]
        , [quarterly_value]
        , [months_in_quarter]
        , [yearly_value]
        , [months_in_year]
    INTO [ssot].[temp_target]
    FROM target_data
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[target]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    SELECT
        * 
    INTO [ssot].[target]
    FROM [ssot].[temp_target]
    ;

    DROP TABLE [ssot].[temp_target];

END;
GO

