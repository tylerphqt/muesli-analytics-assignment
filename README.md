# 📊 Muesli Pty Ltd Project

> **Financial & Operational Analytics Project** | University of Melbourne - BUSA20001 Data Wrangling & Visualisation

A comprehensive business analytics project demonstrating end-to-end data analysis capabilities: from SQL data extraction and Python-based forecasting to interactive Tableau dashboards for executive decision-making.

---

## 🎯 Project Overview

This project showcases two interconnected analytics sub-projects completed for **Muesli Pty Ltd**, a breakfast cereal manufacturer operating across multiple distribution channels and warehouse locations.

| Project | Focus Area | Key Deliverables |
|---------|------------|------------------|
| **Growth Analysis** | Revenue & Profitability | 2-page executive report, contribution margin analysis, product prioritisation recommendations |
| **Supply Chain Dashboard** | Operations & Inventory | Interactive dashboard, stockout prediction model, 10-day production planning tool |

---

## 💼 Business Context

**Muesli Pty Ltd** operates a single production line manufacturing 6 muesli variants (from 12 possible products) in two sizes (500g and 1kg), distributed through three channels:
- **Corner Stores** (CNR) - 7-Eleven, convenience stores
- **Grocery Stores** (GRC) - Woolworths, Coles, IGA
- **Hypermarkets** (HYP) - Aldi, Target, Big W

The company fulfills orders from **3 regional warehouses** (North, South, West) with next-day delivery requirements, making inventory positioning critical for sales performance.

### Key Business Challenges Addressed:
1. **Product Prioritisation**: Which of the 12 possible products should the company focus on?
2. **Contribution Margin Optimisation**: Revenue minus raw material costs by product and channel
3. **Stockout Prevention**: Predicting days until inventory depletion at each location
4. **Production Planning**: Optimising 10-day production cycles for maximum efficiency

---

## 🛠️ Technical Skills Demonstrated

### SQL (MySQL)
- Complex multi-table JOINs across sales, inventory, and production schemas
- Date filtering with parameterised queries for automated reporting
- Aggregations by product, location, channel, and time period
- Custom SQL integration with Tableau data sources

### Python (Pandas, NumPy)
- Sales velocity calculation with inventory-adjusted methodology
- Median-based threshold determination for data quality
- Missing date handling and zero-fill for accurate averages
- Automated CSV output for Tableau integration

### Tableau
- Interactive dashboards with drill-down capabilities
- KPI cards with dynamic calculations
- Parameterised date filtering for automated report updates
- Multi-page executive reports exported to PDF

### Business Analytics
- Contribution margin analysis (Revenue - Raw Material Cost)
- Industry benchmarking using market data
- Stockout prediction (Current Inventory ÷ Daily Sales Velocity)
- Production cycle optimisation recommendations

---

## 📁 Repository Structure

```
muesli-analytics-assignment/
│
├── README.md                          # This file
├── data/
│   ├── product_costs.csv              # Raw material costs by product
│   ├── industry_sales.csv             # Industry benchmark data
│   └── sample_daily_sales_velocity.csv # Output from Python analysis
│
├── notebooks/
│   └── sales_velocity_calculation.ipynb  # Python notebook for stockout prediction
│
├── sql/
│   ├── 01_sales_analysis.sql          # Revenue and margin queries
│   ├── 02_inventory_analysis.sql      # Stock levels by location
│   ├── 03_production_analysis.sql     # Production yields and pending orders
│   └── 04_kpi_calculations.sql        # Dashboard KPI queries
│
├── tableau/
│   └── README.md                      # Tableau workbook descriptions
│
└── docs/
    ├── database_schema.md             # ERD documentation
    └── business_background.md         # Case study context
```

---

## 📈 Project 1: Growth Analysis Report

### Objective
Assess company growth and short-term viability by analysing revenue, contribution margins, and product performance over the most recent 8 weeks of operations.

### Key Analyses
1. **Revenue by Product & Channel** - Identifying top performers
2. **Contribution Margin Analysis** - Revenue minus raw material costs
3. **Industry Benchmarking** - Company market share vs. total industry sales
4. **Product Prioritisation** - Recommendations for all 12 products

### Technical Implementation
- Parameterised Tableau report with dynamic date filtering
- SQL-based data extraction via Custom SQL in Tableau
- Automated calculations that update with new data
- 2-page PDF export directly from Tableau

### Sample Insight
> *"Products with higher contribution margins per unit (Blueberry, Strawberry) should be prioritised over volume leaders (Original, Raisin) to maximise profitability given production capacity constraints."*

---

## 📊 Project 2: Supply Chain Dashboard

### Objective
Design an interactive dashboard supporting the Supply Chain & Logistics Manager in production planning decisions for 10-day production cycles.

### Dashboard Components
| Component | Metric | Purpose |
|-----------|--------|---------|
| KPI Cards | Sales, Production, Costs (28-day) | At-a-glance performance |
| Inventory Matrix | Units by Product × Location | Current stock status |
| Stockout Prediction | Days until depletion | Resupply prioritisation |
| Production vs Sales | 28-day comparison by product | Demand-supply alignment |
| Monthly Benchmark | Current vs. prior 2 months | Trend identification |
| Inventory Trends | 28-day levels by product/location | Pattern recognition |

### Stockout Prediction Methodology

The stockout prediction model required a sophisticated approach due to **inventory-constrained sales history**:

```
Standard Approach (Flawed):
Days to Stockout = Current Inventory ÷ Average Daily Sales

Problem: Low inventory days artificially suppress sales figures,
         understating true demand and overestimating days of supply.
```

**Solution Implemented:**
1. Calculate **median order quantity** per product (typical customer order size)
2. Exclude days where **opening inventory < median order quantity** (stockout days)
3. Include days with **zero sales but sufficient inventory** (true zero-demand days)
4. Calculate adjusted daily sales velocity per product-location combination

See `notebooks/sales_velocity_calculation.ipynb` for full implementation.

---

## 🗃️ Database Schema

The company database follows an ERP structure with four main schemas:

### Sales Schema
- `Sales_Orders` → `Sales_Order_Items` → `Materials`
- `Customers` (with Region and Channel codes)
- `Sales_Invoices`

### Production & Inventory Schema
- `Production_Orders` → `Production_Yields`
- `Inventory_Counts` (by Material × Location × Date)

### Procurement Schema
- `Purchase_Orders` → `Purchase_Order_Items`

### Accounting Schema
- `GL_Postings` → `GL_Posting_Entries` → `GL_Accounts`

**Key Location Codes:**
| Code | Description |
|------|-------------|
| 88 | Raw Materials, Factory |
| 02 | Finished Goods, Factory |
| 02N | Finished Goods, North |
| 02S | Finished Goods, South |
| 02W | Finished Goods, West |

---

## 🔑 Key Learnings & Skills Applied

### For Financial Analysis Roles:
- **Performance Reporting**: Automated weekly/monthly reports with parameterised date ranges
- **Contribution Margin Analysis**: Product-level profitability without fixed cost allocation
- **Variance Analysis**: Actual vs. benchmark comparisons across dimensions
- **Data Interpretation**: Translating patterns into actionable business recommendations

### For Business Analyst Roles:
- **Stakeholder Communication**: Executive summaries and informal guidance
- **Decision Support**: Dashboard design for operational decision-making
- **Process Automation**: Minimising manual intervention in recurring reports
- **Cross-functional Understanding**: Sales, production, logistics, and finance integration

---

## 📧 Contact

**Tyler Pham**  
(tylerphqt@gmail.com)|(https://www.linkedin.com/in/quocthangpham/)

---

*This project was completed as part of BUSA20001 Data Wrangling & Visualisation at the University of Melbourne. Data has been anonymised and modified for showcase purposes.*
