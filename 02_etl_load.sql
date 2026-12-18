USE SuperstoreDB;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- 1. Segments
INSERT INTO dbo.Segments (SegmentName)
SELECT DISTINCT LTRIM(RTRIM(Segment))
FROM dbo.stg_Superstore;

-- 2. Customers
INSERT INTO dbo.Customers (CustomerID, CustomerName, SegmentID)
SELECT
    s.Customer_ID,
    MIN(LTRIM(RTRIM(s.Customer_Name))),
    seg.SegmentID
FROM dbo.stg_Superstore s
INNER JOIN dbo.Segments seg
    ON LTRIM(RTRIM(s.Segment)) = seg.SegmentName
GROUP BY s.Customer_ID, seg.SegmentID;

-- 3. ShipModes
INSERT INTO dbo.ShipModes (ShipModeName)
SELECT DISTINCT LTRIM(RTRIM(Ship_Mode))
FROM dbo.stg_Superstore;

-- 4. Regions
INSERT INTO dbo.Regions (RegionName)
SELECT DISTINCT LTRIM(RTRIM(Region))
FROM dbo.stg_Superstore;

-- 5. Locations (معالجة Postal_Code الفاضي وتحويله لـ NULL)
INSERT INTO dbo.Locations (Country, State, City, PostalCode, RegionID)
SELECT DISTINCT
    LTRIM(RTRIM(s.Country)),
    LTRIM(RTRIM(s.State)),
    LTRIM(RTRIM(s.City)),
    NULLIF(LTRIM(RTRIM(s.Postal_Code)), ''),
    r.RegionID
FROM dbo.stg_Superstore s
INNER JOIN dbo.Regions r
    ON LTRIM(RTRIM(s.Region)) = r.RegionName;

-- 6. Categories
INSERT INTO dbo.Categories (CategoryName)
SELECT DISTINCT LTRIM(RTRIM(Category))
FROM dbo.stg_Superstore;

-- 7. SubCategories
INSERT INTO dbo.SubCategories (SubCategoryName, CategoryID)
SELECT DISTINCT
    LTRIM(RTRIM(s.Sub_Category)),
    c.CategoryID
FROM dbo.stg_Superstore s
INNER JOIN dbo.Categories c
    ON LTRIM(RTRIM(s.Category)) = c.CategoryName;

-- 8. Products (توحيد اسم المنتج للـ Product_ID المكرر بأكتر من اسم)
INSERT INTO dbo.Products (ProductID, ProductName, SubCategoryID)
SELECT
    s.Product_ID,
    MIN(LTRIM(RTRIM(s.Product_Name))),
    sc.SubCategoryID
FROM dbo.stg_Superstore s
INNER JOIN dbo.SubCategories sc
    ON LTRIM(RTRIM(s.Sub_Category)) = sc.SubCategoryName
GROUP BY s.Product_ID, sc.SubCategoryID;

-- 9. Orders
INSERT INTO dbo.Orders (OrderID, OrderDate, ShipDate, CustomerID, ShipModeID, LocationID)
SELECT DISTINCT
    s.Order_ID,
    TRY_CONVERT(DATE, s.Order_Date, 101),
    TRY_CONVERT(DATE, s.Ship_Date, 101),
    s.Customer_ID,
    sm.ShipModeID,
    l.LocationID
FROM dbo.stg_Superstore s
INNER JOIN dbo.ShipModes sm
    ON LTRIM(RTRIM(s.Ship_Mode)) = sm.ShipModeName
INNER JOIN dbo.Regions r
    ON LTRIM(RTRIM(s.Region)) = r.RegionName
INNER JOIN dbo.Locations l
    ON  l.Country  = LTRIM(RTRIM(s.Country))
    AND l.State    = LTRIM(RTRIM(s.State))
    AND l.City     = LTRIM(RTRIM(s.City))
    AND l.RegionID = r.RegionID
    AND ISNULL(l.PostalCode, '') = ISNULL(NULLIF(LTRIM(RTRIM(s.Postal_Code)), ''), '');

-- 10. OrderItems
INSERT INTO dbo.OrderItems (OrderID, ProductID, Sales, Quantity, Discount, Profit)
SELECT
    s.Order_ID,
    s.Product_ID,
    s.Sales,
    s.Quantity,
    s.Discount,
    s.Profit
FROM dbo.stg_Superstore s;

COMMIT TRANSACTION;
GO

-- ============================================================
-- Data Reconciliation Check: مقارنة قبل وبعد النقل
-- ============================================================
SELECT
    'Before (Staging)'          AS Stage,
    COUNT(*)                    AS Row_Count,
    COUNT(DISTINCT Order_ID)    AS Unique_Orders,
    SUM(Sales)                  AS Total_Sales,
    SUM(Profit)                 AS Total_Profit
FROM dbo.stg_Superstore

UNION ALL

SELECT
    'After (Normalized 3NF)'    AS Stage,
    COUNT(*)                    AS Row_Count,
    COUNT(DISTINCT o.OrderID)   AS Unique_Orders,
    SUM(oi.Sales)               AS Total_Sales,
    SUM(oi.Profit)              AS Total_Profit
FROM dbo.OrderItems oi
INNER JOIN dbo.Orders o
    ON oi.OrderID = o.OrderID;