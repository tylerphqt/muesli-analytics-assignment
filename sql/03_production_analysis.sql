-- =============================================================================
-- MUESLI PTY LTD - PRODUCTION ANALYSIS QUERIES
-- Purpose: Production planning support for Supply Chain Dashboard
-- Author: [Your Name]
-- =============================================================================

-- -----------------------------------------------------------------------------
-- PARAMETERS
-- -----------------------------------------------------------------------------
DECLARE @ReportDate DATE = '2023-09-01';
DECLARE @AnalysisDays INT = 28;
DECLARE @AnalysisStart DATE = DATEADD(DAY, -@AnalysisDays, @ReportDate);

-- =============================================================================
-- QUERY 1: PRODUCTION YIELDS - PAST 28 DAYS
-- Actual production output by product
-- =============================================================================

SELECT 
    py.Yield_Date,
    po.Material_Code,
    m.Material_Name,
    m.Unit_Size,
    py.Yield AS Production_Quantity
FROM Production_Yields py
JOIN Production_Orders po ON py.Document_Number = po.Document_Number
JOIN Materials m ON po.Material_Code = m.Material_Code
WHERE py.Yield_Date BETWEEN @AnalysisStart AND @ReportDate
ORDER BY py.Yield_Date DESC, po.Material_Code;


-- =============================================================================
-- QUERY 2: TOTAL PRODUCTION BY PRODUCT (28 DAYS)
-- Aggregated production summary
-- =============================================================================

SELECT 
    po.Material_Code,
    m.Material_Name,
    m.Unit_Size,
    COUNT(DISTINCT py.Yield_Date) AS Production_Days,
    SUM(py.Yield) AS Total_Production,
    AVG(py.Yield) AS Avg_Daily_Yield
FROM Production_Yields py
JOIN Production_Orders po ON py.Document_Number = po.Document_Number
JOIN Materials m ON po.Material_Code = m.Material_Code
WHERE py.Yield_Date BETWEEN @AnalysisStart AND @ReportDate
GROUP BY po.Material_Code, m.Material_Name, m.Unit_Size
ORDER BY Total_Production DESC;


-- =============================================================================
-- QUERY 3: PENDING PRODUCTION ORDERS
-- Scheduled production not yet completed
-- =============================================================================

SELECT 
    po.Document_Number,
    po.Material_Code,
    m.Material_Name,
    m.Unit_Size,
    po.Planned_Quantity,
    po.Scheduled_Start,
    po.Scheduled_End,
    ISNULL(SUM(py.Yield), 0) AS Produced_So_Far,
    po.Planned_Quantity - ISNULL(SUM(py.Yield), 0) AS Remaining_Quantity
FROM Production_Orders po
JOIN Materials m ON po.Material_Code = m.Material_Code
LEFT JOIN Production_Yields py ON po.Document_Number = py.Document_Number
WHERE po.Scheduled_End >= @ReportDate
   OR (po.Planned_Quantity - ISNULL(py.Yield, 0)) > 0  -- Not fully completed
GROUP BY 
    po.Document_Number,
    po.Material_Code,
    m.Material_Name,
    m.Unit_Size,
    po.Planned_Quantity,
    po.Scheduled_Start,
    po.Scheduled_End
HAVING po.Planned_Quantity > ISNULL(SUM(py.Yield), 0)
ORDER BY po.Scheduled_Start;


-- =============================================================================
-- QUERY 4: PRODUCTION VS SALES COMPARISON (28 DAYS)
-- Key metric for production planning decisions
-- =============================================================================

WITH Production AS (
    SELECT 
        po.Material_Code,
        SUM(py.Yield) AS Total_Production
    FROM Production_Yields py
    JOIN Production_Orders po ON py.Document_Number = po.Document_Number
    WHERE py.Yield_Date BETWEEN @AnalysisStart AND @ReportDate
    GROUP BY po.Material_Code
),
Sales AS (
    SELECT 
        soi.Material_Code,
        SUM(soi.Quantity) AS Total_Sales
    FROM Sales_Orders so
    JOIN Sales_Order_Items soi ON so.Document_Number = soi.Document_Number
    WHERE so.Delivery_Date BETWEEN @AnalysisStart AND @ReportDate
    GROUP BY soi.Material_Code
)
SELECT 
    m.Material_Code,
    m.Material_Name,
    m.Unit_Size,
    ISNULL(p.Total_Production, 0) AS Production_Units,
    ISNULL(s.Total_Sales, 0) AS Sales_Units,
    ISNULL(p.Total_Production, 0) - ISNULL(s.Total_Sales, 0) AS Net_Inventory_Change,
    CASE 
        WHEN ISNULL(s.Total_Sales, 0) = 0 THEN NULL
        ELSE CAST(ISNULL(p.Total_Production, 0) AS FLOAT) / s.Total_Sales * 100
    END AS Production_Coverage_Pct
FROM Materials m
LEFT JOIN Production p ON m.Material_Code = p.Material_Code
LEFT JOIN Sales s ON m.Material_Code = s.Material_Code
WHERE m.Type_Code = 'FERT'
ORDER BY Net_Inventory_Change ASC;


-- =============================================================================
-- QUERY 5: DAILY PRODUCTION SCHEDULE
-- What was produced on each day
-- =============================================================================

SELECT 
    py.Yield_Date,
    po.Material_Code,
    m.Material_Name,
    py.Yield AS Daily_Production,
    DATEPART(WEEKDAY, py.Yield_Date) AS Day_Of_Week
FROM Production_Yields py
JOIN Production_Orders po ON py.Document_Number = po.Document_Number
JOIN Materials m ON po.Material_Code = m.Material_Code
WHERE py.Yield_Date BETWEEN @AnalysisStart AND @ReportDate
ORDER BY py.Yield_Date DESC, po.Material_Code;


-- =============================================================================
-- QUERY 6: PRODUCTION EFFICIENCY - PLANNED VS ACTUAL
-- Compare scheduled quantities to actual yields
-- =============================================================================

SELECT 
    po.Document_Number,
    po.Material_Code,
    m.Material_Name,
    po.Planned_Quantity,
    SUM(py.Yield) AS Actual_Yield,
    SUM(py.Yield) - po.Planned_Quantity AS Variance,
    CAST(SUM(py.Yield) AS FLOAT) / NULLIF(po.Planned_Quantity, 0) * 100 AS Yield_Efficiency_Pct,
    MIN(py.Yield_Date) AS First_Yield_Date,
    MAX(py.Yield_Date) AS Last_Yield_Date
FROM Production_Orders po
JOIN Materials m ON po.Material_Code = m.Material_Code
LEFT JOIN Production_Yields py ON po.Document_Number = py.Document_Number
WHERE py.Yield_Date BETWEEN @AnalysisStart AND @ReportDate
GROUP BY po.Document_Number, po.Material_Code, m.Material_Name, po.Planned_Quantity
ORDER BY Last_Yield_Date DESC;


-- =============================================================================
-- QUERY 7: PRODUCTION MIX ANALYSIS
-- Percentage of production devoted to each product
-- =============================================================================

WITH TotalProduction AS (
    SELECT SUM(py.Yield) AS Grand_Total
    FROM Production_Yields py
    WHERE py.Yield_Date BETWEEN @AnalysisStart AND @ReportDate
)
SELECT 
    po.Material_Code,
    m.Material_Name,
    m.Unit_Size,
    SUM(py.Yield) AS Production_Units,
    CAST(SUM(py.Yield) AS FLOAT) / tp.Grand_Total * 100 AS Pct_Of_Total_Production,
    COUNT(DISTINCT py.Yield_Date) AS Production_Days,
    CAST(COUNT(DISTINCT py.Yield_Date) AS FLOAT) / @AnalysisDays * 100 AS Pct_Of_Days_Produced
FROM Production_Yields py
JOIN Production_Orders po ON py.Document_Number = po.Document_Number
JOIN Materials m ON po.Material_Code = m.Material_Code
CROSS JOIN TotalProduction tp
WHERE py.Yield_Date BETWEEN @AnalysisStart AND @ReportDate
GROUP BY po.Material_Code, m.Material_Name, m.Unit_Size, tp.Grand_Total
ORDER BY Production_Units DESC;


-- =============================================================================
-- QUERY 8: PENDING PRODUCTION SUMMARY (FOR KPI)
-- Total units in production pipeline
-- =============================================================================

SELECT 
    SUM(po.Planned_Quantity - ISNULL(completed.Yield_Total, 0)) AS Total_Pending_Units,
    COUNT(DISTINCT po.Document_Number) AS Pending_Orders,
    MIN(po.Scheduled_Start) AS Earliest_Start,
    MAX(po.Scheduled_End) AS Latest_End
FROM Production_Orders po
LEFT JOIN (
    SELECT Document_Number, SUM(Yield) AS Yield_Total
    FROM Production_Yields
    GROUP BY Document_Number
) completed ON po.Document_Number = completed.Document_Number
WHERE po.Scheduled_End >= @ReportDate
   OR po.Planned_Quantity > ISNULL(completed.Yield_Total, 0);


-- =============================================================================
-- QUERY 9: RECOMMENDED PRODUCTION PRIORITY
-- Based on inventory levels and sales velocity
-- =============================================================================

WITH CurrentInventory AS (
    SELECT 
        ic.Material_Code,
        SUM(ic.Closing_Quantity) AS Total_Inventory
    FROM Inventory_Counts ic
    WHERE ic.Inventory_Date = (
        SELECT MAX(Inventory_Date) 
        FROM Inventory_Counts 
        WHERE Inventory_Date <= @ReportDate
    )
    AND ic.Location_Code IN ('02', '02N', '02S', '02W')
    GROUP BY ic.Material_Code
),
SalesVelocity AS (
    SELECT 
        soi.Material_Code,
        SUM(soi.Quantity) / @AnalysisDays AS Daily_Sales
    FROM Sales_Orders so
    JOIN Sales_Order_Items soi ON so.Document_Number = soi.Document_Number
    WHERE so.Delivery_Date BETWEEN @AnalysisStart AND @ReportDate
    GROUP BY soi.Material_Code
),
PendingProduction AS (
    SELECT 
        po.Material_Code,
        SUM(po.Planned_Quantity - ISNULL(py.Yield_Total, 0)) AS Pending_Units
    FROM Production_Orders po
    LEFT JOIN (
        SELECT Document_Number, SUM(Yield) AS Yield_Total
        FROM Production_Yields
        GROUP BY Document_Number
    ) py ON po.Document_Number = py.Document_Number
    WHERE po.Scheduled_End >= @ReportDate
    GROUP BY po.Material_Code
)
SELECT 
    m.Material_Code,
    m.Material_Name,
    m.Unit_Size,
    ISNULL(ci.Total_Inventory, 0) AS Current_Inventory,
    ISNULL(pp.Pending_Units, 0) AS Pending_Production,
    ISNULL(ci.Total_Inventory, 0) + ISNULL(pp.Pending_Units, 0) AS Projected_Inventory,
    ISNULL(sv.Daily_Sales, 0) AS Daily_Sales_Rate,
    CASE 
        WHEN ISNULL(sv.Daily_Sales, 0) = 0 THEN 999
        ELSE (ISNULL(ci.Total_Inventory, 0) + ISNULL(pp.Pending_Units, 0)) / sv.Daily_Sales
    END AS Days_Of_Supply,
    -- Priority ranking: lower days of supply = higher priority
    ROW_NUMBER() OVER (
        ORDER BY 
            CASE 
                WHEN ISNULL(sv.Daily_Sales, 0) = 0 THEN 999
                ELSE (ISNULL(ci.Total_Inventory, 0) + ISNULL(pp.Pending_Units, 0)) / sv.Daily_Sales
            END ASC
    ) AS Production_Priority
FROM Materials m
LEFT JOIN CurrentInventory ci ON m.Material_Code = ci.Material_Code
LEFT JOIN SalesVelocity sv ON m.Material_Code = sv.Material_Code
LEFT JOIN PendingProduction pp ON m.Material_Code = pp.Material_Code
WHERE m.Type_Code = 'FERT'
ORDER BY Days_Of_Supply ASC;
