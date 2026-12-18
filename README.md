# Superstore Relational Database Migration & Analytics (SQL Server)

<p>
  <img src="https://img.shields.io/badge/Microsoft%20SQL%20Server-CC2927?style=flat-square&logo=microsoftsqlserver&logoColor=white" alt="Microsoft SQL Server" />
  <img src="https://img.shields.io/badge/T--SQL-DDL%20%7C%20ETL%20%7C%20Views%20%7C%20SPs-0078D4?style=flat-square" alt="T-SQL" />
  <img src="https://img.shields.io/badge/Schema-3NF%20%2810%20Tables%29-2EA043?style=flat-square" alt="3NF Schema" />
  <img src="https://img.shields.io/badge/License-MIT-blue?style=flat-square" alt="MIT License" />
</p>

An end-to-end relational database project migrating a flat 21-column retail sales CSV (`superstore_raw_data.csv`, 3,000 rows) into a normalized **3NF SQL Server database** (`SuperstoreDB`). Built with strict data integrity constraints, transactional ETL loading, zero-loss reconciliation checks, covering indexes, reporting views, and parameterized stored procedures.

## Business Problem

The business managed all orders, customers, products, shipping tiers, and regional addresses inside a single flat CSV file. This caused heavy data redundancy, update anomalies (changing a customer or product meant editing hundreds of rows), and slow reporting.

**Goal:** Redesign the data into a clean 3NF schema in SQL Server, migrate all historical rows without losing or duplicating a single record, verify totals before and after migration, and expose ready-to-use reporting objects.

## Project Highlights

| Metric | Value |
| :--- | :--- |
| Raw Rows Migrated | **3,000** (`OrderItems`) |
| Unique Orders | **1,427** |
| Unique Customers | **220** |
| Unique Products | **28** |
| Normalized Tables (3NF) | **10** |
| Covering Non-Clustered Indexes | **6** |
| Reporting Views | **3** |
| Parameterized Stored Procedures | **2** |
| Reconciliation Match | **100%** (Row Count, Sales, Profit) |

## Live ERD (SQL Server Management Studio)

<p>
  <img src="Diagram.png" alt="Superstore 3NF ERD" width="100%" />
</p>

## Database Architecture (3NF)

To eliminate redundancy and transitive dependencies (such as `Product -> SubCategory -> Category`), the flat file was split into 10 normalized tables:

- **`Segments`**: Customer segments (`Consumer`, `Corporate`, `Home Office`).
- **`Customers`**: Unique customers linked to `Segments`.
- **`ShipModes`**: Four shipping tiers.
- **`Regions`**: Geographic regions (`East`, `West`, `Central`, `South`).
- **`Locations`**: Shipping addresses (`Country`, `State`, `City`, `PostalCode`, `RegionID`). Linked to `Orders` rather than `Customers` because the same customer can ship orders to different cities.
- **`Categories` & `SubCategories`**: Two-level product hierarchy removing transitive dependencies.
- **`Products`**: Unique product catalog linked to `SubCategories`.
- **`Orders`**: Order headers with `OrderDate`, `ShipDate`, `CustomerID`, `ShipModeID`, and `LocationID`.
- **`OrderItems`**: Line-level transactions (`Sales`, `Quantity`, `Discount`, `Profit`) resolving the many-to-many relationship between `Orders` and `Products`.

```mermaid
erDiagram
    Segments ||--o{ Customers : "classifies"
    Customers ||--o{ Orders : "places"
    ShipModes ||--o{ Orders : "ships_via"
    Regions ||--o{ Locations : "contains"
    Locations ||--o{ Orders : "delivered_to"
    Categories ||--o{ SubCategories : "groups"
    SubCategories ||--o{ Products : "categorizes"
    Orders ||--|{ OrderItems : "contains"
    Products ||--o{ OrderItems : "included_in"
```

### Data Integrity Constraints
- Explicit **Primary Keys** and **Foreign Keys** across all 10 tables.
- **`UNIQUE`** constraints on lookup names and `(OrderID, ProductID)` inside `OrderItems` to block duplicate line items.
- **`CHECK`** constraints enforcing `ShipDate >= OrderDate`, `Sales >= 0`, `Quantity > 0`, and `Discount BETWEEN 0 AND 1` (while allowing negative `Profit` for discounted loss-making orders).
- **`DEFAULT (0.00)`** constraint on `OrderItems.Discount`.

## Data Quality Issues Handled in ETL

1. **Duplicate Product IDs with Different Names:** Two product IDs (`FUR-CH-10001215` and `TEC-PH-10002275`) appeared under two naming variants in the raw file. Standardized to a single canonical name per `ProductID` during ETL using `MIN()` with `GROUP BY` to avoid primary key violations.
2. **Missing Postal Codes:** 179 rows (Burlington, Vermont) had blank postal codes. Converted blanks to `NULL` via `NULLIF` and used a `NULL`-safe `ISNULL` join during `Orders` loading so zero records were dropped.
3. **Date Standardization:** Safely parsed `MM/DD/YYYY` strings into native SQL Server `DATE` columns using `TRY_CONVERT(DATE, ..., 101)`.
4. **Atomic Loading:** Wrapped the full migration in a transaction (`SET XACT_ABORT ON; BEGIN TRANSACTION ... COMMIT`) so any error rolls back cleanly.

## Data Reconciliation (Before vs. After Migration)

Run at the end of `02_etl_load.sql` to verify zero data loss or duplication:

| Stage | Row Count | Unique Orders | Total Sales | Total Profit |
| :--- | :---: | :---: | :---: | :---: |
| **Before (`dbo.stg_Superstore`)** | 3,000 | 1,427 | 1,828,592.91 | 278,362.20 |
| **After (Normalized 3NF)** | 3,000 | 1,427 | 1,828,592.91 | 278,362.20 |

<p>
  <img src="Reconciliation.png" alt="Data Reconciliation Results in SSMS" width="600" />
</p>

## Performance Indexes

Added 6 non-clustered covering indexes (`INCLUDE`) in `03_indexes.sql` targeting foreign keys and reporting filters:

- `IX_Orders_OrderDate` on `Orders (OrderDate)`
- `IX_Orders_CustomerID` on `Orders (CustomerID)`
- `IX_Orders_LocationID` on `Orders (LocationID)`
- `IX_OrderItems_ProductID` on `OrderItems (ProductID)`
- `IX_Products_SubCategoryID` on `Products (SubCategoryID)`
- `IX_Customers_SegmentID` on `Customers (SegmentID)`

## Reporting Views & Stored Procedures

### Views (`04_views.sql`)
- **`dbo.vw_MonthlySalesAndProfit`**: Year/month trend with order count, units sold, sales, profit, and profit margin %.
- **`dbo.vw_CategoryProfitability`**: Category and sub-category breakdown including average discount %, margin %, and count of loss-making line items.
- **`dbo.vw_RegionalPerformance`**: Region, state, and customer segment metrics (unique customers, orders, sales, profit, margin %).

### Stored Procedures (`05_stored_procedures.sql`)
- **`dbo.sp_GetCustomerOrderHistory`**: Searches by `@CustomerID` or partial `@CustomerName` (validates at least one parameter is provided). Returns a customer KPI summary and full line-item order history.
- **`dbo.sp_GetSalesReportByDateRange`**: Filters by `@StartDate`, `@EndDate`, and optional `@RegionName` (validates `@StartDate <= @EndDate`). Returns an executive KPI summary and category breakdown.

```sql
-- Look up customer summary and order history
EXEC dbo.sp_GetCustomerOrderHistory @CustomerID = 'AC-17955';

-- Regional sales and profit analysis for 2025
EXEC dbo.sp_GetSalesReportByDateRange
    @StartDate  = '2025-01-01',
    @EndDate    = '2025-12-31',
    @RegionName = 'West';
```

## Project Files & Execution Order

| Order | File | Purpose |
| :---: | :--- | :--- |
| 1 | `superstore_raw_data.csv` | Raw flat sales dataset (3,000 rows, 21 columns) imported into `dbo.stg_Superstore` |
| 2 | `01_schema_ddl.sql` | Creates all 10 normalized 3NF tables and integrity constraints |
| 3 | `02_etl_load.sql` | Transactional ETL load from staging + reconciliation query |
| 4 | `03_indexes.sql` | Adds 6 non-clustered covering indexes for query performance |
| 5 | `04_views.sql` | Creates 3 reporting views for sales and profitability |
| 6 | `05_stored_procedures.sql` | Creates 2 parameterized stored procedures with input validation |

## How to Run Locally (SQL Server / SSMS)

1. Create a new database named `SuperstoreDB`.
2. Right-click `SuperstoreDB` -> **Tasks -> Import Flat File...** and import `superstore_raw_data.csv` as `dbo.stg_Superstore`:
   - Set `Postal_Code` to `nvarchar(50)` with **Allow Nulls** checked.
   - Set `Sales` and `Profit` to `decimal(12,2)` and `Discount` to `decimal(5,2)`.
3. Run scripts `01_schema_ddl.sql` through `05_stored_procedures.sql` in order.
4. *(Optional)* Open **Database Diagrams** in SSMS and add all 10 normalized tables to inspect the live ERD.

## Author

**El Sayed Samir Farag** — Data Engineer & Machine Learning  
GitHub: [@el-sayedsamir](https://github.com/el-sayedsamir)

## License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.
