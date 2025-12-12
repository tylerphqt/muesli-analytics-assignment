# Tableau Workbooks

## Overview

This folder would contain the Tableau workbook files (.twbx) for the two main deliverables:

1. **Growth_Analysis_Report.twbx** - 2-page executive report
2. **Supply_Chain_Dashboard.twbx** - Interactive operational dashboard

*Note: Tableau workbook files are not included in this repository due to database connection dependencies. The documentation below describes the implementation.*

---

## Project 1: Growth Analysis Report

### Purpose
Assess company growth and short-term viability by analysing revenue, contribution margins, and product performance over the most recent 8 weeks.

### Report Structure

**Page 1: Revenue and Margin Analysis**
- KPI cards: Total Revenue, Contribution Margin, Units Sold
- Revenue trend by week (line chart)
- Revenue by product (horizontal bar chart)
- Contribution margin by product (bar chart with margin % labels)

**Page 2: Market Position and Recommendations**
- Market share vs industry (bullet chart or bar comparison)
- Product-channel revenue matrix (heat map)
- Recommendations summary (text with supporting mini-charts)

### Key Tableau Features Used
- Parameters: Report Date (Friday selector), Analysis Period (weeks)
- Calculated Fields: Contribution Margin, Margin %, Week Number
- Custom SQL: Data source connects via Custom SQL for pre-aggregation

---

## Project 2: Supply Chain Dashboard

### Purpose
Interactive dashboard supporting the Supply Chain and Logistics Manager in 10-day production cycle planning decisions.

### Dashboard Components

| Component | Chart Type | Interaction |
|-----------|------------|-------------|
| KPI Cards | Text/BANs | None |
| Inventory Matrix | Highlight Table | Click to filter |
| Stockout Prediction | Heat Map | Tooltip details |
| Pending Production | Bar Chart | Tooltip |
| Production vs Sales | Grouped Bar | Filter by product |
| Monthly Benchmark | Small Multiples | Filter by location |
| Inventory Trends | Line Chart | Filter by product/location |

### Stockout Prediction Calculation

```
// In Tableau calculated field
Days_Until_Stockout = [Current_Inventory] / [Daily_Sales_Velocity]

// Color coding
IF [Days_Until_Stockout] < 3 THEN "Critical"
ELSEIF [Days_Until_Stockout] < 7 THEN "Warning"
ELSE "OK"
END
```

---

## Automation Workflow

To update reports with new data:

1. Run Python notebook to refresh daily_sales_velocity.csv
2. Open Tableau workbook
3. Update Report Date parameter to current Friday
4. Refresh data extracts
5. Export PDF or publish dashboard

Estimated time: Less than 1 hour per update cycle
