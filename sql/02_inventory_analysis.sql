-- =============================================================================
-- MUESLI PTY LTD - INVENTORY ANALYSIS QUERIES
-- Purpose: Stock levels and inventory management for Supply Chain Dashboard
-- Author: [Your Name]
-- =============================================================================

-- -----------------------------------------------------------------------------
-- PARAMETERS
-- -----------------------------------------------------------------------------
DECLARE @ReportDate DATE = '2023-09-01';
DECLARE @AnalysisDays INT = 28;
DECLARE @AnalysisStart DATE = DATEADD(DAY, -@AnalysisDays, @ReportDate);

-- =============================================================================
-- QUERY 1: CURRENT INVENTORY BY PRODUCT AND LOCATION
-- Latest stock counts across all warehouses
-- =============================================================================

SELECT 
    ic.Material_Code,
    m.Material_Name,
    m.Unit_Size,
    ic.Location_Code,
    CASE ic.Location_Code
        WHEN '02' THEN 'Factory'
        WHEN '02N' THEN 'North'
        WHEN '02S' THEN 'South'
        WHEN '02W' THEN 'West'
    END AS Location_Name,
    ic.Closing_Quantity AS Current_Inventory,
    ic.Inventory_Date
FROM Inventory_Counts ic
JOIN Materials m ON ic.Material_Code = m.Material_Code
WHERE ic.Inventory_Date = (
    SELECT MAX(Inventory_Date) 
    FROM Inventory_Counts 
    WHERE Inventory_Date <= @ReportDate
)
AND ic.Location_Code IN ('02', '02N', '02S', '02W')
AND m.Type_Code = 'FERT'
ORDER BY ic.Material_Code, ic.Location_Code;


-- =============================================================================
-- QUERY 2: INVENTORY LEVELS OVER TIME (28 DAYS)
-- For trend visualization on dashboard
-- =============================================================================

SELECT 
    ic.Inventory_Date,
    ic.Material_Code,
    m.Material_Name,
    ic.Location_Code,
    CASE ic.Location_Code
        WHEN '02' THEN 'Factory'
        WHEN '02N' THEN 'North'
        WHEN '02S' THEN 'South'
        WHEN '02W' THEN 'West'
    END AS Location_Name,
    ic.Closing_Quantity
FROM Inventory_Counts ic
JOIN Materials m ON ic.Material_Code = m.Material_Code
WHERE ic.Inventory_Date BETWEEN @AnalysisStart AND @ReportDate
  AND ic.Location_Code IN ('02', '02N', '02S', '02W')
  AND m.Type_Code = 'FERT'
ORDER BY ic.Inventory_Date, ic.Material_Code, ic.Location_Code;


-- =============================================================================
-- QUERY 3: TOTAL INVENTORY BY LOCATION
-- Aggregate stock levels for KPI cards
-- =============================================================================

SELECT 
    ic.Location_Code,
    CASE ic.Location_Code
        WHEN '02' THEN 'Factory'
        WHEN '02N' THEN 'North'
        WHEN '02S' THEN 'South'
        WHEN '02W' THEN 'West'
    END AS Location_Name,
    SUM(ic.Closing_Quantity) AS Total_Inventory,
    COUNT(DISTINCT ic.Material_Code) AS Product_Count
FROM Inventory_Counts ic
JOIN Materials m ON ic.Material_Code = m.Material_Code
WHERE ic.Inventory_Date = (
    SELECT MAX(Inventory_Date) 
    FROM Inventory_Counts 
    WHERE Inventory_Date <= @ReportDate
)
AND ic.Location_Code IN ('02', '02N', '02S', '02W')
AND m.Type_Code = 'FERT'
GROUP BY ic.Location_Code
ORDER BY ic.Location_Code;


-- =============================================================================
-- QUERY 4: LOW STOCK ALERTS
-- Products below threshold at each location
-- =============================================================================

DECLARE @MinStockThreshold INT = 1000;

SELECT 
    ic.Material_Code,
    m.Material_Name,
    ic.Location_Code,
    CASE ic.Location_Code
        WHEN '02' THEN 'Factory'
        WHEN '02N' THEN 'North'
        WHEN '02S' THEN 'South'
        WHEN '02W' THEN 'West'
    END AS Location_Name,
    ic.Closing_Quantity AS Current_Stock,
    @MinStockThreshold AS Threshold,
    CASE 
        WHEN ic.Closing_Quantity = 0 THEN 'STOCKOUT'
        WHEN ic.Closing_Quantity < @MinStockThreshold THEN 'LOW'
        ELSE 'OK'
    END AS Stock_Status
FROM Inventory_Counts ic
JOIN Materials m ON ic.Material_Code = m.Material_Code
WHERE ic.Inventory_Date = (
    SELECT MAX(Inventory_Date) 
    FROM Inventory_Counts 
    WHERE Inventory_Date <= @ReportDate
)
AND ic.Location_Code IN ('02N', '02S', '02W')  -- Distribution centres only
AND m.Type_Code = 'FERT'
AND ic.Closing_Quantity < @MinStockThreshold
ORDER BY ic.Closing_Quantity ASC;


-- =============================================================================
-- QUERY 5: INVENTORY TURNOVER ANALYSIS
-- Compare stock levels to sales velocity
-- =============================================================================

WITH CurrentInventory AS (
    SELECT 
        ic.Material_Code,
        ic.Location_Code,
        ic.Closing_Quantity
    FROM Inventory_Counts ic
    WHERE ic.Inventory_Date = (
        SELECT MAX(Inventory_Date) 
        FROM Inventory_Counts 
        WHERE Inventory_Date <= @ReportDate
    )
    AND ic.Location_Code IN ('02N', '02S', '02W')
),
SalesVelocity AS (
    -- Average daily sales per product-location over past 28 days
    SELECT 
        soi.Material_Code,
        CASE 
            WHEN c.Region_Code IN ('05', '07', '10') THEN '02W'
            WHEN c.Region_Code IN ('06', '08', '09', '16') THEN '02S'
            ELSE '02N'
        END AS Location_Code,
        SUM(soi.Quantity) / @AnalysisDays AS Avg_Daily_Sales
    FROM Sales_Orders so
    JOIN Sales_Order_Items soi ON so.Document_Number = soi.Document_Number
    JOIN Customers c ON so.Customer_ID = c.Customer_ID
    WHERE so.Delivery_Date BETWEEN @AnalysisStart AND @ReportDate
    GROUP BY 
        soi.Material_Code,
        CASE 
            WHEN c.Region_Code IN ('05', '07', '10') THEN '02W'
            WHEN c.Region_Code IN ('06', '08', '09', '16') THEN '02S'
            ELSE '02N'
        END
)
SELECT 
    ci.Material_Code,
    m.Material_Name,
    ci.Location_Code,
    ci.Closing_Quantity AS Current_Inventory,
    ISNULL(sv.Avg_Daily_Sales, 0) AS Daily_Sales_Velocity,
    CASE 
        WHEN ISNULL(sv.Avg_Daily_Sales, 0) = 0 THEN NULL
        ELSE ci.Closing_Quantity / sv.Avg_Daily_Sales
    END AS Days_Of_Supply
FROM CurrentInventory ci
JOIN Materials m ON ci.Material_Code = m.Material_Code
LEFT JOIN SalesVelocity sv 
    ON ci.Material_Code = sv.Material_Code 
    AND ci.Location_Code = sv.Location_Code
ORDER BY Days_Of_Supply ASC;


-- =============================================================================
-- QUERY 6: STOCK MOVEMENT SUMMARY
-- Inflows and outflows by location
-- =============================================================================

WITH DailyChanges AS (
    SELECT 
        ic.Material_Code,
        ic.Location_Code,
        ic.Inventory_Date,
        ic.Closing_Quantity,
        LAG(ic.Closing_Quantity) OVER (
            PARTITION BY ic.Material_Code, ic.Location_Code 
            ORDER BY ic.Inventory_Date
        ) AS Previous_Quantity
    FROM Inventory_Counts ic
    WHERE ic.Inventory_Date BETWEEN @AnalysisStart AND @ReportDate
      AND ic.Location_Code IN ('02', '02N', '02S', '02W')
)
SELECT 
    Location_Code,
    CASE Location_Code
        WHEN '02' THEN 'Factory'
        WHEN '02N' THEN 'North'
        WHEN '02S' THEN 'South'
        WHEN '02W' THEN 'West'
    END AS Location_Name,
    SUM(CASE WHEN Closing_Quantity > ISNULL(Previous_Quantity, 0) 
             THEN Closing_Quantity - ISNULL(Previous_Quantity, 0) 
             ELSE 0 END) AS Total_Inflow,
    SUM(CASE WHEN Closing_Quantity < ISNULL(Previous_Quantity, 0) 
             THEN ISNULL(Previous_Quantity, 0) - Closing_Quantity 
             ELSE 0 END) AS Total_Outflow
FROM DailyChanges
WHERE Previous_Quantity IS NOT NULL
GROUP BY Location_Code
ORDER BY Location_Code;


-- =============================================================================
-- QUERY 7: INVENTORY VS TARGET LEVELS
-- Compare actual inventory to policy limits
-- =============================================================================

DECLARE @FactoryMax INT = 100000;
DECLARE @WarehouseMax INT = 50000;

SELECT 
    ic.Location_Code,
    CASE ic.Location_Code
        WHEN '02' THEN 'Factory'
        WHEN '02N' THEN 'North'
        WHEN '02S' THEN 'South'
        WHEN '02W' THEN 'West'
    END AS Location_Name,
    SUM(ic.Closing_Quantity) AS Current_Total,
    CASE 
        WHEN ic.Location_Code = '02' THEN @FactoryMax
        ELSE @WarehouseMax
    END AS Max_Target,
    CASE 
        WHEN ic.Location_Code = '02' THEN @FactoryMax
        ELSE @WarehouseMax
    END - SUM(ic.Closing_Quantity) AS Available_Capacity,
    CAST(SUM(ic.Closing_Quantity) AS FLOAT) / 
        CASE 
            WHEN ic.Location_Code = '02' THEN @FactoryMax
            ELSE @WarehouseMax
        END * 100 AS Utilization_Pct
FROM Inventory_Counts ic
JOIN Materials m ON ic.Material_Code = m.Material_Code
WHERE ic.Inventory_Date = (
    SELECT MAX(Inventory_Date) 
    FROM Inventory_Counts 
    WHERE Inventory_Date <= @ReportDate
)
AND ic.Location_Code IN ('02', '02N', '02S', '02W')
AND m.Type_Code = 'FERT'
GROUP BY ic.Location_Code
ORDER BY ic.Location_Code;
