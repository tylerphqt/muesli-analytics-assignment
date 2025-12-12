-- =============================================================================
-- MUESLI PTY LTD - KPI CALCULATION QUERIES
-- Purpose: Dashboard KPI cards and summary metrics
-- Author: [Your Name]
-- =============================================================================

-- -----------------------------------------------------------------------------
-- PARAMETERS
-- -----------------------------------------------------------------------------
DECLARE @ReportDate DATE = '2023-09-01';
DECLARE @AnalysisDays INT = 28;
DECLARE @AnalysisStart DATE = DATEADD(DAY, -@AnalysisDays, @ReportDate);

-- =============================================================================
-- KPI 1: TOTAL SALES (UNITS) - PAST 28 DAYS
-- =============================================================================

SELECT 
    'Sales Units (28d)' AS KPI_Name,
    SUM(soi.Quantity) AS KPI_Value,
    'units' AS Unit
FROM Sales_Orders so
JOIN Sales_Order_Items soi ON so.Document_Number = soi.Document_Number
JOIN Materials m ON soi.Material_Code = m.Material_Code
WHERE so.Delivery_Date BETWEEN @AnalysisStart AND @ReportDate
  AND m.Type_Code = 'FERT';


-- =============================================================================
-- KPI 2: PRODUCTION YIELDS (UNITS) - PAST 28 DAYS
-- =============================================================================

SELECT 
    'Production Yields (28d)' AS KPI_Name,
    SUM(py.Yield) AS KPI_Value,
    'units' AS Unit
FROM Production_Yields py
WHERE py.Yield_Date BETWEEN @AnalysisStart AND @ReportDate;


-- =============================================================================
-- KPI 3: PENDING PRODUCTION (UNITS)
-- =============================================================================

SELECT 
    'Pending Production' AS KPI_Name,
    SUM(po.Planned_Quantity - ISNULL(completed.Yield_Total, 0)) AS KPI_Value,
    'units' AS Unit
FROM Production_Orders po
LEFT JOIN (
    SELECT Document_Number, SUM(Yield) AS Yield_Total
    FROM Production_Yields
    GROUP BY Document_Number
) completed ON po.Document_Number = completed.Document_Number
WHERE po.Scheduled_End >= @ReportDate
   OR po.Planned_Quantity > ISNULL(completed.Yield_Total, 0);


-- =============================================================================
-- KPI 4: SHIPPING COSTS - PAST 28 DAYS
-- Account 472000 = Shipping/Logistics costs
-- =============================================================================

SELECT 
    'Shipping Costs (28d)' AS KPI_Name,
    SUM(gle.Amount) AS KPI_Value,
    'AUD' AS Unit
FROM GL_Postings glp
JOIN GL_Posting_Entries gle ON glp.Document_Number = gle.Document_Number
WHERE glp.Posting_Date BETWEEN @AnalysisStart AND @ReportDate
  AND gle.Account_Number = 472000
  AND gle.DR_CR = 'DR';


-- =============================================================================
-- KPI 5: WAREHOUSING COSTS - PAST 28 DAYS
-- Account 478100 = Warehousing costs
-- =============================================================================

SELECT 
    'Warehousing Costs (28d)' AS KPI_Name,
    SUM(gle.Amount) AS KPI_Value,
    'AUD' AS Unit
FROM GL_Postings glp
JOIN GL_Posting_Entries gle ON glp.Document_Number = gle.Document_Number
WHERE glp.Posting_Date BETWEEN @AnalysisStart AND @ReportDate
  AND gle.Account_Number = 478100
  AND gle.DR_CR = 'DR';


-- =============================================================================
-- COMBINED KPI SUMMARY
-- All KPIs in one query for dashboard
-- =============================================================================

SELECT KPI_Name, KPI_Value, Unit
FROM (
    -- Sales Units
    SELECT 
        'Sales Units (28d)' AS KPI_Name,
        SUM(soi.Quantity) AS KPI_Value,
        'units' AS Unit,
        1 AS Sort_Order
    FROM Sales_Orders so
    JOIN Sales_Order_Items soi ON so.Document_Number = soi.Document_Number
    JOIN Materials m ON soi.Material_Code = m.Material_Code
    WHERE so.Delivery_Date BETWEEN @AnalysisStart AND @ReportDate
      AND m.Type_Code = 'FERT'
    
    UNION ALL
    
    -- Production Yields
    SELECT 
        'Production Yields (28d)' AS KPI_Name,
        SUM(py.Yield) AS KPI_Value,
        'units' AS Unit,
        2 AS Sort_Order
    FROM Production_Yields py
    WHERE py.Yield_Date BETWEEN @AnalysisStart AND @ReportDate
    
    UNION ALL
    
    -- Pending Production
    SELECT 
        'Pending Production' AS KPI_Name,
        SUM(po.Planned_Quantity - ISNULL(completed.Yield_Total, 0)) AS KPI_Value,
        'units' AS Unit,
        3 AS Sort_Order
    FROM Production_Orders po
    LEFT JOIN (
        SELECT Document_Number, SUM(Yield) AS Yield_Total
        FROM Production_Yields
        GROUP BY Document_Number
    ) completed ON po.Document_Number = completed.Document_Number
    WHERE po.Scheduled_End >= @ReportDate
       OR po.Planned_Quantity > ISNULL(completed.Yield_Total, 0)
    
    UNION ALL
    
    -- Shipping Costs
    SELECT 
        'Shipping Costs (28d)' AS KPI_Name,
        SUM(gle.Amount) AS KPI_Value,
        'AUD' AS Unit,
        4 AS Sort_Order
    FROM GL_Postings glp
    JOIN GL_Posting_Entries gle ON glp.Document_Number = gle.Document_Number
    WHERE glp.Posting_Date BETWEEN @AnalysisStart AND @ReportDate
      AND gle.Account_Number = 472000
      AND gle.DR_CR = 'DR'
    
    UNION ALL
    
    -- Warehousing Costs
    SELECT 
        'Warehousing Costs (28d)' AS KPI_Name,
        SUM(gle.Amount) AS KPI_Value,
        'AUD' AS Unit,
        5 AS Sort_Order
    FROM GL_Postings glp
    JOIN GL_Posting_Entries gle ON glp.Document_Number = gle.Document_Number
    WHERE glp.Posting_Date BETWEEN @AnalysisStart AND @ReportDate
      AND gle.Account_Number = 478100
      AND gle.DR_CR = 'DR'
) AS KPI_Summary
ORDER BY Sort_Order;


-- =============================================================================
-- MONTHLY BENCHMARK COMPARISON
-- Current month vs previous 2 months by product and location
-- =============================================================================

DECLARE @CurrentMonthStart DATE = DATEADD(DAY, 1, EOMONTH(@ReportDate, -1));
DECLARE @PreviousMonth1Start DATE = DATEADD(MONTH, -1, @CurrentMonthStart);
DECLARE @PreviousMonth2Start DATE = DATEADD(MONTH, -2, @CurrentMonthStart);

SELECT 
    soi.Material_Code,
    m.Material_Name,
    CASE 
        WHEN c.Region_Code IN ('05', '07', '10') THEN 'West'
        WHEN c.Region_Code IN ('06', '08', '09', '16') THEN 'South'
        ELSE 'North'
    END AS Region,
    SUM(CASE 
        WHEN so.Delivery_Date >= @CurrentMonthStart THEN soi.Quantity 
        ELSE 0 
    END) AS Current_Month_Units,
    SUM(CASE 
        WHEN so.Delivery_Date >= @PreviousMonth1Start 
         AND so.Delivery_Date < @CurrentMonthStart THEN soi.Quantity 
        ELSE 0 
    END) AS Previous_Month_1_Units,
    SUM(CASE 
        WHEN so.Delivery_Date >= @PreviousMonth2Start 
         AND so.Delivery_Date < @PreviousMonth1Start THEN soi.Quantity 
        ELSE 0 
    END) AS Previous_Month_2_Units
FROM Sales_Orders so
JOIN Sales_Order_Items soi ON so.Document_Number = soi.Document_Number
JOIN Materials m ON soi.Material_Code = m.Material_Code
JOIN Customers c ON so.Customer_ID = c.Customer_ID
WHERE so.Delivery_Date >= @PreviousMonth2Start
  AND so.Delivery_Date <= @ReportDate
  AND m.Type_Code = 'FERT'
GROUP BY 
    soi.Material_Code, 
    m.Material_Name,
    CASE 
        WHEN c.Region_Code IN ('05', '07', '10') THEN 'West'
        WHEN c.Region_Code IN ('06', '08', '09', '16') THEN 'South'
        ELSE 'North'
    END
ORDER BY soi.Material_Code, Region;


-- =============================================================================
-- TOTAL REVENUE (28 DAYS)
-- For growth analysis report
-- =============================================================================

SELECT 
    'Total Revenue (28d)' AS KPI_Name,
    SUM(si.Amount) AS KPI_Value,
    'AUD' AS Unit
FROM Sales_Invoices si
JOIN Sales_Orders so ON si.Document_Number = so.Document_Number
WHERE si.Invoice_Date BETWEEN @AnalysisStart AND @ReportDate;


-- =============================================================================
-- CONTRIBUTION MARGIN (28 DAYS)
-- Revenue minus raw material costs
-- =============================================================================

SELECT 
    'Contribution Margin (28d)' AS KPI_Name,
    SUM(soi.Quantity * soi.Price) - SUM(soi.Quantity * pc.Cost) AS KPI_Value,
    'AUD' AS Unit
FROM Sales_Orders so
JOIN Sales_Order_Items soi ON so.Document_Number = soi.Document_Number
JOIN Materials m ON soi.Material_Code = m.Material_Code
LEFT JOIN ProductCosts pc ON m.Material_Code = pc.Material_Code
WHERE so.Delivery_Date BETWEEN @AnalysisStart AND @ReportDate
  AND m.Type_Code = 'FERT';


-- =============================================================================
-- YEAR-TO-DATE METRICS
-- For context in growth analysis
-- =============================================================================

DECLARE @YearStart DATE = DATEFROMPARTS(YEAR(@ReportDate), 1, 1);

SELECT 
    'YTD Revenue' AS KPI_Name,
    SUM(si.Amount) AS KPI_Value,
    'AUD' AS Unit
FROM Sales_Invoices si
WHERE si.Invoice_Date BETWEEN @YearStart AND @ReportDate

UNION ALL

SELECT 
    'YTD Units Sold' AS KPI_Name,
    SUM(soi.Quantity) AS KPI_Value,
    'units' AS Unit
FROM Sales_Orders so
JOIN Sales_Order_Items soi ON so.Document_Number = soi.Document_Number
JOIN Materials m ON soi.Material_Code = m.Material_Code
WHERE so.Delivery_Date BETWEEN @YearStart AND @ReportDate
  AND m.Type_Code = 'FERT'

UNION ALL

SELECT 
    'YTD Production' AS KPI_Name,
    SUM(py.Yield) AS KPI_Value,
    'units' AS Unit
FROM Production_Yields py
WHERE py.Yield_Date BETWEEN @YearStart AND @ReportDate;
