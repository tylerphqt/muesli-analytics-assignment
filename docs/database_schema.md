# Database Schema Documentation

## Muesli Pty Ltd - ERP Database Structure

This document describes the database schema used by Muesli Pty Ltd's enterprise system.

---

## Schema Overview

The database consists of four main functional areas:

| Schema | Purpose | Key Tables |
|--------|---------|------------|
| **Sales** | Customer orders and invoicing | Sales_Orders, Sales_Order_Items, Customers, Sales_Invoices |
| **Production & Inventory** | Manufacturing and stock management | Production_Orders, Production_Yields, Inventory_Counts |
| **Procurement** | Raw material purchasing | Purchase_Orders, Purchase_Order_Items |
| **Accounting** | General ledger transactions | GL_Postings, GL_Posting_Entries, GL_Accounts |

---

## Sales Schema

### Materials
Master table for all products (raw materials and finished goods).

| Column | Type | Description |
|--------|------|-------------|
| Material_Code | VARCHAR (PK) | Unique product identifier (e.g., BB-F01) |
| Type_Code | VARCHAR | 'FERT' = Finished Goods, 'ROH' = Raw Materials |
| Unit_Size | VARCHAR | Package size (e.g., '500 g', '1 kg') |
| Material_Name | VARCHAR | Product description |

**Material Code Convention:**
- BB-F01 to BB-F06: 500g products
- BB-F11 to BB-F16: 1kg products

### Customers

| Column | Type | Description |
|--------|------|-------------|
| Customer_ID | VARCHAR (PK) | Customer identifier |
| Region_Code | VARCHAR | Geographic region (01-16) |
| Channel_Code | VARCHAR | Customer type code |

**Channel Codes:**
- 10 = Hypermarkets (Aldi, Target, Big W)
- 12 = Grocery Stores (Woolworths, Coles, IGA)
- 14 = Corner Stores (7-Eleven, convenience)

**Region to Warehouse Mapping:**
- Regions 05, 07, 10 → West warehouse (02W)
- Regions 06, 08, 09, 16 → South warehouse (02S)
- All other regions → North warehouse (02N)

---

## Production & Inventory Schema

### Inventory_Counts
Daily closing inventory by location.

| Column | Type | Description |
|--------|------|-------------|
| Material_Code | VARCHAR (PK, FK1) | Product code |
| Location_Code | VARCHAR (PK) | Warehouse location |
| Inventory_Date | DATE (PK) | Count date |
| Closing_Quantity | INT | End-of-day stock level |

**Location Codes:**
- 88 = Raw Materials, Factory
- 02 = Finished Goods, Factory (main warehouse)
- 02N = Finished Goods, North distribution centre
- 02S = Finished Goods, South distribution centre
- 02W = Finished Goods, West distribution centre

---

## Accounting Schema - Key Accounts

| Account Group | Category | Account Numbers |
|---------------|----------|-----------------|
| Balance Sheet - Assets | Fixed Assets | 1000, 2000, 11000 |
| Balance Sheet - Liabilities | Loans & Payables | 113101, 160000 |
| Income Statement - Income | Sales Revenues | 800000 |
| Income Statement - Expenses | Manufacturing | 400000, 500000, 510000 |
| Income Statement - Expenses | Logistics | 472000, 478100 |
| Income Statement - Expenses | Financing | 476900 |

---

## Data Quality Notes

1. **Weekend Data**: The company does not operate on weekends
2. **Inventory Timing**: Closing inventory recorded at end of day
3. **Sales Constraints**: Sales limited by available inventory at fulfillment warehouse
