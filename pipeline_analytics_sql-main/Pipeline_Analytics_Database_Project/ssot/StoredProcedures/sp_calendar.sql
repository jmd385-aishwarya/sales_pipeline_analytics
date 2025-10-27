CREATE PROCEDURE [ssot].[sp_calendar]

AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (
            SELECT 1
        FROM sys.schemas
        WHERE name = N'ssot'
    )
    BEGIN
        EXEC('CREATE SCHEMA [ssot]')
    END
    ;

    BEGIN TRY
        DROP TABLE if Exists [ssot].[calendar]
    END TRY
    BEGIN CATCH
        /*No Action*/
    END CATCH
    ;

    CREATE TABLE [ssot].[calendar]
        (   [date_key]              INT primary key,
            [date]                  DATE,
            [fulldate_uk]           CHAR(10), -- Date in dd-MM-yyyy format
            [fulldate_usa]          CHAR(10),-- Date in MM-dd-yyyy format
            [day_of_month]          VARCHAR(2), -- Field will hold day number of Month
            [day_suffix]            VARCHAR(4), -- Apply suffix as 1st, 2nd ,3rd etc
            [day_name]              VARCHAR(9), -- Contains name of the day, Sunday, Monday
            [day_of_week_usa]       CHAR(1),-- First Day Sunday=1 and Saturday=7
            [day_of_week_uk]        CHAR(1),-- First Day Monday=1 and Sunday=7
            [day_of_week_in_month]  VARCHAR(2), --1st Monday or 2nd Monday in Month
            [day_of_week_in_year]   VARCHAR(2),
            [day_of_quarter]        VARCHAR(3),
            [day_of_year]           VARCHAR(3),
            [week_of_month]         VARCHAR(1),-- Week Number of Month
            [week_of_quarter]       INT, --Week Number of the Quarter
            [week_of_year]          VARCHAR(2),--Week Number of the Year
            [month]                 VARCHAR(2), --Number of the Month 1 to 12
            [month_name]            VARCHAR(9),--January, February etc
            [month_of_quarter]      VARCHAR(2),-- Month Number belongs to Quarter
            [quarter]               CHAR(1),
            [quarter_name]          VARCHAR(9),--First,Second..
            [year]                  CHAR(4),-- Year value of Date stored in Row
            [year_name]             CHAR(7), --CY 2012,CY 2013
            [month_year]            CHAR(10), --Jan-2013,Feb-2013
            [mmyyyy]                CHAR(6),
            [firstday_of_week]      DATE,
            [lastday_of_week]       DATE,
            [firstday_of_month]     DATE,
            [lastday_of_month]      DATE,
            [firstday_of_quarter]   DATE,
            [lastday_of_quarter]    DATE,
            [firstday_of_year]      DATE,
            [lastday_of_year]       DATE,
            [is_holiday_usa]        BIT,-- Flag 1=National Holiday, 0-No National Holiday
            [is_weekday]            BIT,-- 0=Week End ,1=Week Day
            [holiday_usa]           VARCHAR(50),--Name of Holiday in US
            [is_holiday_uk]         BIT Null,-- Flag 1=National Holiday, 0-No National Holiday
            [holiday_uk]            VARCHAR(50) Null --Name of Holiday in UK
        )
    ;

    /********************************************************************************************/
    --Specify Start Date and End date here
    --Value of Start Date Must be Less than Your End Date

    DECLARE @StartDate DATETIME = '01/01/2000' --Starting value of Date Range
    DECLARE @EndDate DATETIME = '01/01/2051' --End Value of Date Range
    SET DATEFIRST 1

    --Temporary Variables To Hold the Values During Processing of Each Date of Year
    DECLARE
        @day_of_week_in_month   INT,
        @day_of_week_in_year    INT,
        @day_of_quarter       INT,
        @week_of_month        INT,
        @CurrentYear        INT,
        @CurrentMonth       INT,
        @CurrentQuarter     INT

    /*Table Data type to store the day of week count for the month and year*/
    DECLARE @DayOfWeek TABLE (DOW INT, MonthCount INT, QuarterCount INT, YearCount INT)

    INSERT INTO @DayOfWeek VALUES (1, 0, 0, 0)
    INSERT INTO @DayOfWeek VALUES (2, 0, 0, 0)
    INSERT INTO @DayOfWeek VALUES (3, 0, 0, 0)
    INSERT INTO @DayOfWeek VALUES (4, 0, 0, 0)
    INSERT INTO @DayOfWeek VALUES (5, 0, 0, 0)
    INSERT INTO @DayOfWeek VALUES (6, 0, 0, 0)
    INSERT INTO @DayOfWeek VALUES (7, 0, 0, 0)

    --Extract and assign various parts of Values from Current Date to Variable

    DECLARE @CurrentDate AS DATETIME = @StartDate
    SET @CurrentMonth = DATEPART(MM, @CurrentDate)
    SET @CurrentYear = DATEPART(YY, @CurrentDate)
    SET @CurrentQuarter = DATEPART(QQ, @CurrentDate)

    /********************************************************************************************/
    --Proceed only if Start Date(Current date ) is less than End date you specified above

    WHILE @CurrentDate < @EndDate
    BEGIN

    /*Begin day of week logic*/

            /*Check for Change in Month of the Current date if Month changed then
            Change variable value*/
        IF @CurrentMonth != DATEPART(MM, @CurrentDate)
        BEGIN
            UPDATE @DayOfWeek
            SET MonthCount = 0
            SET @CurrentMonth = DATEPART(MM, @CurrentDate)
        END

            /* Check for Change in Quarter of the Current date if Quarter changed then change
            Variable value*/

        IF @CurrentQuarter != DATEPART(QQ, @CurrentDate)
        BEGIN
            UPDATE @DayOfWeek
            SET QuarterCount = 0
            SET @CurrentQuarter = DATEPART(QQ, @CurrentDate)
        END

            /* Check for Change in Year of the Current date if Year changed then change
            Variable value*/


        IF @CurrentYear != DATEPART(YY, @CurrentDate)
        BEGIN
            UPDATE @DayOfWeek
            SET YearCount = 0
            SET @CurrentYear = DATEPART(YY, @CurrentDate)
        END

            -- Set values in table data type created above from variables

        UPDATE @DayOfWeek
        SET
            MonthCount = MonthCount + 1,
            QuarterCount = QuarterCount + 1,
            YearCount = YearCount + 1
        WHERE DOW = DATEPART(DW, @CurrentDate)

        SELECT
            @day_of_week_in_month = MonthCount,
            @day_of_quarter = QuarterCount,
            @day_of_week_in_year = YearCount
        FROM @DayOfWeek
        WHERE DOW = DATEPART(DW, @CurrentDate)

    /*End day of week logic*/


    /* Populate Your ssot Table with values*/

        INSERT INTO [ssot].[calendar]
        SELECT

            CONVERT (char(8),@CurrentDate,112)              AS date_key,
            @CurrentDate                                    AS date,
            CONVERT (char(10),@CurrentDate,103)             AS fulldate_uk,
            CONVERT (char(10),@CurrentDate,101)             AS fulldate_usa,
            DATEPART(DD, @CurrentDate)                      AS day_of_month,
            --Apply Suffix values like 1st, 2nd 3rd etc..
            CASE
                WHEN DATEPART(DD,@CurrentDate) IN (11,12,13)
                THEN CAST(DATEPART(DD,@CurrentDate) AS VARCHAR) + 'th'
                WHEN RIGHT(DATEPART(DD,@CurrentDate),1) = 1
                THEN CAST(DATEPART(DD,@CurrentDate) AS VARCHAR) + 'st'
                WHEN RIGHT(DATEPART(DD,@CurrentDate),1) = 2
                THEN CAST(DATEPART(DD,@CurrentDate) AS VARCHAR) + 'nd'
                WHEN RIGHT(DATEPART(DD,@CurrentDate),1) = 3
                THEN CAST(DATEPART(DD,@CurrentDate) AS VARCHAR) + 'rd'
                ELSE CAST(DATEPART(DD,@CurrentDate) AS VARCHAR) + 'th'
                END                                         AS day_suffix,

            DATENAME(DW, @CurrentDate)                      AS day_name,
            DATEPART(DW, @CurrentDate)                      AS day_of_week_usa,

            -- check for day of week as Per US and change it as per UK format
            DATEPART(DW, @CurrentDate)                      AS day_of_week_uk,

            @day_of_week_in_month                               AS day_of_week_in_month,
            @day_of_week_in_year                                AS day_of_week_in_year,
            DATEDIFF(d, DATEADD(qq, DATEDIFF(qq, 0, @CurrentDate),0), @CurrentDate) + 1                            AS day_of_quarter,
            DATEPART(DY, @CurrentDate)                      AS day_of_year,
            datediff(ww,datediff(d,0,dateadd(m,datediff(m,7,@CurrentDate),0))/7*7,dateadd(d,-1,@CurrentDate))+1     AS week_of_month,
            datediff(ww,datediff(d,0,dateadd(QQ,datediff(QQ,7,@CurrentDate),0))/7*7,dateadd(d,-1,@CurrentDate))+1 AS week_of_quarter,
            DATEPART(WW, @CurrentDate)          AS week_of_year,
            DATEPART(MM, @CurrentDate)          AS month,
            DATENAME(MM, @CurrentDate)          AS month_name,
            CASE
                WHEN DATEPART(MM, @CurrentDate) IN (1, 4, 7, 10) THEN 1
                WHEN DATEPART(MM, @CurrentDate) IN (2, 5, 8, 11) THEN 2
                WHEN DATEPART(MM, @CurrentDate) IN (3, 6, 9, 12) THEN 3
                END AS month_of_quarter,
            DATEPART(QQ, @CurrentDate)          AS quarter,
            CASE DATEPART(QQ, @CurrentDate)
                WHEN 1 THEN 'First'
                WHEN 2 THEN 'Second'
                WHEN 3 THEN 'Third'
                WHEN 4 THEN 'Fourth'
                END AS quarter_name,
            DATEPART(YEAR, @CurrentDate)        AS year,
            'CY ' + CONVERT(VARCHAR, DATEPART(YEAR, @CurrentDate)) AS year_name,
            LEFT(DATENAME(MM, @CurrentDate), 3) + '-' + CONVERT(VARCHAR,
            DATEPART(YY, @CurrentDate))         AS month_year,
            RIGHT('0' + CONVERT(VARCHAR, DATEPART(MM, @CurrentDate)),2) +
            CONVERT(VARCHAR, DATEPART(YY, @CurrentDate))        AS mmyyyy,


            CONVERT(DATETIME, CONVERT(DATE, DATEADD(DD, - (DATEPART(DW,
            @CurrentDate) - 1), @CurrentDate)))                     AS firstday_of_week,
            CONVERT(DATETIME, CONVERT(DATE, DATEADD(DD, - (DATEPART(DW,
            @CurrentDate) - 7), @CurrentDate)))                     AS lastday_of_week,


            CONVERT(DATETIME, CONVERT(DATE, DATEADD(DD, - (DATEPART(DD,
            @CurrentDate) - 1), @CurrentDate)))                     AS firstday_of_month,
            CONVERT(DATETIME, CONVERT(DATE, DATEADD(DD, - (DATEPART(DD,
            (DATEADD(MM, 1, @CurrentDate)))), DATEADD(MM, 1,
            @CurrentDate))))                                        AS lastday_of_month,
            DATEADD(QQ, DATEDIFF(QQ, 0, @CurrentDate), 0) AS firstday_of_quarter,
            DATEADD(QQ, DATEDIFF(QQ, -1, @CurrentDate), -1)         AS lastday_of_quarter,
            CONVERT(DATETIME, '01/01/' + CONVERT(VARCHAR, DATEPART(YY,
            @CurrentDate)))                                         AS firstday_of_year,
            CONVERT(DATETIME, '12/31/' + CONVERT(VARCHAR, DATEPART(YY,
            @CurrentDate)))                                         AS lastday_of_year,
            NULL AS is_holiday_usa,
            CASE DATEPART(DW, @CurrentDate)
                WHEN 1 THEN 0
                WHEN 2 THEN 1
                WHEN 3 THEN 1
                WHEN 4 THEN 1
                WHEN 5 THEN 1
                WHEN 6 THEN 1
                WHEN 7 THEN 0
                END                                                 AS is_weekday,
            NULL AS holiday_usa, Null, Null

        SET @CurrentDate = DATEADD(DD, 1, @CurrentDate)
    END

    /********************************************************************************************/
    -- Update Values of Holiday as per UK Government Declaration for National Holiday.

    /*Update HOLIDAY fields of UK as per Govt. Declaration of National Holiday*/

    -- Good Friday  April 18
        UPDATE [ssot].[calendar]
            SET holiday_uk = 'Good Friday'
        WHERE [month] = 4 AND [day_of_month]  = 18

    -- Easter Monday  April 21
        UPDATE [ssot].[calendar]
            SET holiday_uk = 'Easter Monday'
        WHERE [month] = 4 AND [day_of_month]  = 21

    -- Early May Bank Holiday   May 5
    UPDATE [ssot].[calendar]
            SET holiday_uk = 'Early May Bank Holiday'
        WHERE [month] = 5 AND [day_of_month]  = 5

    -- Spring Bank Holiday  May 26
        UPDATE [ssot].[calendar]
            SET holiday_uk = 'Spring Bank Holiday'
        WHERE [month] = 5 AND [day_of_month]  = 26

    -- Summer Bank Holiday  August 25
        UPDATE [ssot].[calendar]
            SET holiday_uk = 'Summer Bank Holiday'
        WHERE [month] = 8 AND [day_of_month]  = 25

    -- Boxing Day  December 26
        UPDATE [ssot].[calendar]
            SET holiday_uk = 'Boxing Day'
        WHERE [month] = 12 AND [day_of_month]  = 26

    --CHRISTMAS
        UPDATE [ssot].[calendar]
            SET holiday_uk = 'Christmas Day'
        WHERE [month] = 12 AND [day_of_month]  = 25

    --New Years Day
        UPDATE [ssot].[calendar]
            SET holiday_uk  = 'New Year''s Day'
        WHERE [month] = 1 AND [day_of_month] = 1

    --Update flag for UK Holidays 1= Holiday, 0=No Holiday

        UPDATE [ssot].[calendar]
            SET is_holiday_uk  = CASE WHEN holiday_uk   IS NULL
            THEN 0 WHEN holiday_uk   IS NOT NULL THEN 1 END


    -- Step 4.
    -- Update Values of Holiday as per USA Govt. Declaration for National Holiday.

    /*Update HOLIDAY Field of USA In ssot*/

        /*THANKSGIVING - Fourth THURSDAY in November*/
        UPDATE [ssot].[calendar]
            SET holiday_usa = 'Thanksgiving Day'
        WHERE
            [month] = 11
            AND [day_of_week_usa] = 'Thursday'
            AND day_of_week_in_month = 4

        /*CHRISTMAS*/
        UPDATE [ssot].[calendar]
            SET holiday_usa = 'Christmas Day'

        WHERE [month] = 12 AND [day_of_month]  = 25

        /*4th of July*/
        UPDATE [ssot].[calendar]
            SET holiday_usa = 'Independance Day'
        WHERE [month] = 7 AND [day_of_month] = 4

        /*New Years Day*/
        UPDATE [ssot].[calendar]
            SET holiday_usa = 'New Year''s Day'
        WHERE [month] = 1 AND [day_of_month] = 1

        /*Memorial Day - Last Monday in May*/
        UPDATE [ssot].[calendar]
            SET holiday_usa = 'Memorial Day'
        FROM [ssot].[calendar]
        WHERE date_key IN
            (
                SELECT
                MAX(date_key)
            FROM [ssot].[calendar]
            WHERE
                [month_name] = 'May'
                AND [day_of_week_usa]  = 'Monday'
            GROUP BY
                [year],
                [month]
            )

        /*Labor Day - First Monday in September*/
        UPDATE [ssot].[calendar]
            SET holiday_usa = 'Labor Day'
        FROM [ssot].[calendar]
        WHERE date_key IN
            (
                SELECT
                MIN(date_key)
            FROM [ssot].[calendar]
            WHERE
                [month_name] = 'September'
                AND [day_of_week_usa] = 'Monday'
            GROUP BY
                [year],
                [month]
            )

        /*Valentine's Day*/
        UPDATE [ssot].[calendar]
            SET holiday_usa = 'Valentine''s Day'
        WHERE
            [month] = 2
            AND [day_of_month] = 14

        /*Saint Patrick's Day*/
        UPDATE [ssot].[calendar]
            SET holiday_usa = 'Saint Patrick''s Day'
        WHERE
            [month] = 3
            AND [day_of_month] = 17

        /*Martin Luthor King Day - Third Monday in January starting in 1983*/
        UPDATE [ssot].[calendar]
            SET holiday_usa = 'Martin Luthor King Jr Day'
        WHERE
            [month] = 1
            AND [day_of_week_usa]  = 'Monday'
            AND [year] >= 1983
            AND day_of_week_in_month = 3

        /*President's Day - Third Monday in February*/
        UPDATE [ssot].[calendar]
            SET holiday_usa = 'President''s Day'
        WHERE
            [month] = 2
            AND [day_of_week_usa] = 'Monday'
            AND day_of_week_in_month = 3

        /*Mother's Day - Second Sunday of May*/
        UPDATE [ssot].[calendar]
            SET holiday_usa = 'Mother''s Day'
        WHERE
            [month] = 5
            AND [day_of_week_usa] = 'Sunday'
            AND day_of_week_in_month = 2

        /*Father's Day - Third Sunday of June*/
        UPDATE [ssot].[calendar]
            SET holiday_usa = 'Father''s Day'
        WHERE
            [month] = 6
            AND [day_of_week_usa] = 'Sunday'
            AND day_of_week_in_month = 3

        /*Halloween 10/31*/
        UPDATE [ssot].[calendar]
            SET holiday_usa = 'Halloween'
        WHERE
            [month] = 10
            AND [day_of_month] = 31

        /*Election Day - The first Tuesday after the first Monday in November*/
        BEGIN
        DECLARE @Holidays TABLE (ID INT IDENTITY(1,1),
        DateID int, Week TINYINT, YEAR CHAR(4), DAY CHAR(2))

            INSERT INTO @Holidays(DateID, [Year],[Day])
            SELECT
                date_key,
                [year],
                [day_of_month]
            FROM [ssot].[calendar]
            WHERE
                [month] = 11
                AND [day_of_week_usa] = 'Monday'
            ORDER BY
                YEAR,
                day_of_month

            DECLARE @CNTR INT, @POS INT, @STARTYEAR INT, @ENDYEAR INT, @MINDAY INT

            SELECT
                @CURRENTYEAR = MIN([year])
                , @STARTYEAR = MIN([year])
                , @ENDYEAR = MAX([year])
            FROM @Holidays

            WHILE @CURRENTYEAR <= @ENDYEAR
            BEGIN
                SELECT @CNTR = COUNT([year])
                FROM @Holidays
                WHERE [year] = @CURRENTYEAR

                SET @POS = 1

                WHILE @POS <= @CNTR
                BEGIN
                    SELECT @MINDAY = MIN(DAY)
                    FROM @Holidays
                    WHERE
                        [year] = @CURRENTYEAR
                        AND [Week] IS NULL

                    UPDATE @Holidays
                        SET [Week] = @POS
                    WHERE
                        [year] = @CURRENTYEAR
                        AND [Day] = @MINDAY

                    SELECT @POS = @POS + 1
                END

                SELECT @CURRENTYEAR = @CURRENTYEAR + 1
            END

            UPDATE [ssot].[calendar]
                SET holiday_usa  = 'Election Day'
            FROM [ssot].[calendar] DT
                JOIN @Holidays HL ON (HL.DateID + 1) = DT.date_key
            WHERE
                [Week] = 1
        END
        --set flag for USA holidays in ssot
        UPDATE [ssot].[calendar]
    SET is_holiday_usa = CASE WHEN holiday_usa  IS NULL THEN 0 WHEN holiday_usa  IS NOT NULL THEN 1 END

END;
GO

