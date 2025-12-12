-- =============================================================================
-- MUESLI PTY LTD - SALES ANALYSIS QUERIES
-- Purpose: Revenue and contribution margin analysis for Growth Report
-- Author: [Your Name]
-- =============================================================================

-- -----------------------------------------------------------------------------
-- PARAMETERS (Adjust these for each reporting period)
-- In Tableau, these would be Tableau Parameters
-- -----------------------------------------------------------------------------
-- @ReportDate: The Friday end date for the analysis period
-- @AnalysisWeeks: Number of weeks to include (default: 8)

DECLARE @ReportDate DATE = '2023-09-01';
DECLARE @AnalysisWeeks INT = 8;
DECLARE @AnalysisStart DATE = DATEADD(WEEK, -@AnalysisWeeks, @ReportDate);

-- =============================================================================
-- QUERY 1: TOTAL REVENUE BY PRODUCT
-- Shows revenue performance for each product over the analysis period
-- =============================================================================

SELECT 
    m.Material_Code,
    m.Material_Name,
    m.Unit_Size,
    SUM(soi.Quantity) AS Units_Sold,
    SUM(soi.Quantity * soi.Price) AS Total_Revenue,
    COUNT(DISTINCT so.Document_Number) AS Order_Count
FROM Sales_Orders so
JOIN Sales_Order_Items soi ON so.Document_Number = soi.Document_Number
JOIN Materials m ON soi.Material_Code = m.Material_Code
WHERE so.Delivery_Date BETWEEN @AnalysisStart AND @ReportDate
  AND m.Type_Code = 'FERT'  -- Finished goods only
GROUP BY m.Material_Code, m.Material_Name, m.Unit_Size
ORDER BY Total_Revenue DESC;


-- =============================================================================
-- QUERY 2: REVENUE BY CHANNEL
-- Compares performance across Corner Stores, Grocery Stores, Hypermarkets
-- =============================================================================

SELECT 
    CASE c.Channel_Code
        WHEN '10' THEN 'Hypermarkets'
        WHEN '12' THEN 'Grocery Stores'
        WHEN '14' THEN 'Corner Stores'
    END AS Channel_Name,
    c.Channel_Code,
    SUM(soi.Quantity) AS Units_Sold,
    SUM(soi.Quantity * soi.Price) AS Total_Revenue,
    AVG(soi.Price) AS Avg_Unit_Price,
    COUNT(DISTINCT so.Customer_ID) AS Active_Customers
FROM Sales_Orders so
JOIN Sales_Order_Items soi ON so.Document_Number = soi.Document_Number
JOIN Customers c ON so.Customer_ID = c.Customer_ID
WHERE so.Delivery_Date BETWEEN @AnalysisStart AND @ReportDate
GROUP BY c.Channel_Code
ORDER BY Total_Revenue DESC;


-- =============================================================================
-- QUERY 3: CONTRIBUTION MARGIN BY PRODUCT
-- Revenue minus raw material cost (key profitability metric)
-- Note: Joins with product_costs.csv data imported as ProductCosts table
-- =============================================================================

SELECT 
    m.Material_Code,
    m.Material_Name,
    m.Unit_Size,
    SUM(soi.Quantity) AS Units_Sold,
    SUM(soi.Quantity * soi.Price) AS Revenue,
    SUM(soi.Quantity * pc.Cost) AS Raw_Material_Cost,
    SUM(soi.Quantity * soi.Price) - SUM(soi.Quantity * pc.Cost) AS Contribution_Margin,
    (SUM(soi.Quantity * soi.Price) - SUM(soi.Quantity * pc.Cost)) 
        / SUM(soi.Quantity * soi.Price) * 100 AS Margin_Percentage
FROM Sales_Orders so
JOIN Sales_Order_Items soi ON so.Document_Number = soi.Document_Number
JOIN Materials m ON soi.Material_Code = m.Material_Code
LEFT JOIN ProductCosts pc ON m.Material_Code = pc.Material_Code
WHERE so.Delivery_Date BETWEEN @AnalysisStart AND @ReportDate
  AND m.Type_Code = 'FERT'
GROUP BY m.Material_Code, m.Material_Name, m.Unit_Size
ORDER BY Contribution_Margin DESC;


-- =============================================================================
-- QUERY 4: WEEKLY SALES TREND
-- Time series for trend visualization
-- =============================================================================

SELECT 
    DATEADD(DAY, 1 - DATEPART(WEEKDAY, so.Delivery_Date), so.Delivery_Date) AS Week_Starting,
    m.Material_Code,
    m.Material_Name,
    SUM(soi.Quantity) AS Units_Sold,
    SUM(soi.Quantity * soi.Price) AS Revenue
FROM Sales_Orders so
JOIN Sales_Order_Items soi ON so.Document_Number = soi.Document_Number
JOIN Materials m ON soi.Material_Code = m.Material_Code
WHERE so.Delivery_Date BETWEEN @AnalysisStart AND @ReportDate
  AND m.Type_Code = 'FERT'
GROUP BY 
    DATEADD(DAY, 1 - DATEPART(WEEKDAY, so.Delivery_Date), so.Delivery_Date),
    m.Material_Code,
    m.Material_Name
ORDER BY Week_Starting, m.Material_Code;


-- =============================================================================
-- QUERY 5: PRODUCT-CHANNEL MATRIX
-- Cross-tabulation for detailed analysis
-- =============================================================================

SELECT 
    m.Material_Code,
    m.Material_Name,
    CASE c.Channel_Code
        WHEN '10' THEN 'Hypermarkets'
        WHEN '12' THEN 'Grocery Stores'
        WHEN '14' THEN 'Corner Stores'
    END AS Channel_Name,
    SUM(soi.Quantity) AS Units_Sold,
    SUM(soi.Quantity * soi.Price) AS Revenue,
    AVG(soi.Price) AS Avg_Price
FROM Sales_Orders so
JOIN Sales_Order_Items soi ON so.Document_Number = soi.Document_Number
JOIN Materials m ON soi.Material_Code = m.Material_Code
JOIN Customers c ON so.Customer_ID = c.Customer_ID
WHERE so.Delivery_Date BETWEEN @AnalysisStart AND @ReportDate
  AND m.Type_Code = 'FERT'
GROUP BY m.Material_Code, m.Material_Name, c.Channel_Code
ORDER BY m.Material_Code, Revenue DESC;


-- =============================================================================
-- QUERY 6: MARKET SHARE CALCULATION
-- Compare company sales to industry totals
-- Note: Industry data from industry_sales.csv imported as IndustrySales table
-- =============================================================================

WITH CompanySales AS (
    SELECT 
        DATEADD(DAY, 1 - DATEPART(WEEKDAY, so.Delivery_Date), so.Delivery_Date) AS Week_Beginning,
        CASE c.Channel_Code
            WHEN '10' THEN 'HYP'
            WHEN '12' THEN 'GRC'
            WHEN '14' THEN 'CNR'
        END AS Channel,
        SUBSTRING(m.Material_Name, 1, 3) AS Variant,  -- Extract variant code
        m.Unit_Size AS Size,
        SUM(soi.Quantity) AS Company_Volume,
        SUM(soi.Quantity * soi.Price) AS Company_Value
    FROM Sales_Orders so
    JOIN Sales_Order_Items soi ON so.Document_Number = soi.Document_Number
    JOIN Materials m ON soi.Material_Code = m.Material_Code
    JOIN Customers c ON so.Customer_ID = c.Customer_ID
    WHERE so.Delivery_Date BETWEEN @AnalysisStart AND @ReportDate
      AND m.Type_Code = 'FERT'
    GROUP BY 
        DATEADD(DAY, 1 - DATEPART(WEEKDAY, so.Delivery_Date), so.Delivery_Date),
        c.Channel_Code,
        SUBSTRING(m.Material_Name, 1, 3),
        m.Unit_Size
)
SELECT 
    cs.Week_Beginning,
    cs.Channel,
    cs.Variant,
    cs.Size,
    cs.Company_Volume,
    cs.Company_Value,
    ind.Sales_Volume AS Industry_Volume,
    ind.Sales_Value AS Industry_Value,
    CAST(cs.Company_Volume AS FLOAT) / NULLIF(ind.Sales_Volume, 0) * 100 AS Volume_Share_Pct,
    CAST(cs.Company_Value AS FLOAT) / NULLIF(ind.Sales_Value, 0) * 100 AS Value_Share_Pct
FROM CompanySales cs
LEFT JOIN IndustrySales ind 
    ON cs.Week_Beginning = ind.Week_Beginning
    AND cs.Channel = ind.Channel
    AND cs.Variant = ind.Variant
    AND cs.Size = ind.Size
ORDER BY cs.Week_Beginning, cs.Channel, cs.Variant;


-- =============================================================================
-- QUERY 7: TOP CUSTOMERS BY REVENUE
-- Identify key accounts
-- =============================================================================

SELECT TOP 20
    c.Customer_ID,
    c.Region_Code,
    CASE c.Channel_Code
        WHEN '10' THEN 'Hypermarkets'
        WHEN '12' THEN 'Grocery Stores'
        WHEN '14' THEN 'Corner Stores'
    END AS Channel_Name,
    COUNT(DISTINCT so.Document_Number) AS Order_Count,
    SUM(si.Amount) AS Total_Revenue,
    AVG(si.Amount) AS Avg_Order_Value
FROM Sales_Orders so
JOIN Sales_Invoices si ON so.Document_Number = si.Document_Number
JOIN Customers c ON so.Customer_ID = c.Customer_ID
WHERE so.Delivery_Date BETWEEN @AnalysisStart AND @ReportDate
GROUP BY c.Customer_ID, c.Region_Code, c.Channel_Code
ORDER BY Total_Revenue DESC;


-- =============================================================================
-- QUERY 8: REVENUE BY WAREHOUSE REGION
-- Geographic distribution of sales
-- =============================================================================

SELECT 
    CASE 
        WHEN c.Region_Code IN ('05', '07', '10') THEN 'West'
        WHEN c.Region_Code IN ('06', '08', '09', '16') THEN 'South'
        ELSE 'North'
    END AS Fulfillment_Region,
    m.Material_Code,
    m.Material_Name,
    SUM(soi.Quantity) AS Units_Sold,
    SUM(soi.Quantity * soi.Price) AS Revenue
FROM Sales_Orders so
JOIN Sales_Order_Items soi ON so.Document_Number = soi.Document_Number
JOIN Materials m ON soi.Material_Code = m.Material_Code
JOIN Customers c ON so.Customer_ID = c.Customer_ID
WHERE so.Delivery_Date BETWEEN @AnalysisStart AND @ReportDate
  AND m.Type_Code = 'FERT'
GROUP BY 
    CASE 
        WHEN c.Region_Code IN ('05', '07', '10') THEN 'West'
        WHEN c.Region_Code IN ('06', '08', '09', '16') THEN 'South'
        ELSE 'North'
    END,
    m.Material_Code,
    m.Material_Name
ORDER BY Fulfillment_Region, Revenue DESC;
