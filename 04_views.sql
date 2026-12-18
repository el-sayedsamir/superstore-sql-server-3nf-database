USE SuperstoreDB;
GO

-- ============================================================
-- View 1: Monthly Sales & Profit Trend
-- ============================================================
CREATE OR ALTER VIEW dbo.vw_MonthlySalesAndProfit
AS
SELECT
    YEAR(o.OrderDate)                                              AS OrderYear,
    MONTH(o.OrderDate)                                             AS OrderMonth,
    COUNT(DISTINCT o.OrderID)                                      AS TotalOrders,
    SUM(oi.Quantity)                                               AS TotalUnitsSold,
    SUM(oi.Sales)                                                  AS TotalSales,
    SUM(oi.Profit)                                                 AS TotalProfit,
    CAST(
        (SUM(oi.Profit) / NULLIF(SUM(oi.Sales), 0)) * 100
        AS DECIMAL(6, 2)
    )                                                              AS ProfitMarginPct
FROM dbo.Orders o
INNER JOIN dbo.OrderItems oi
    ON o.OrderID = oi.OrderID
GROUP BY
    YEAR(o.OrderDate),
    MONTH(o.OrderDate);
GO

-- ============================================================
-- View 2: Category & Sub-Category Profitability Analysis
-- ============================================================
CREATE OR ALTER VIEW dbo.vw_CategoryProfitability
AS
SELECT
    c.CategoryName,
    sc.SubCategoryName,
    COUNT(DISTINCT o.OrderID)                                      AS TotalOrders,
    SUM(oi.Quantity)                                               AS TotalUnitsSold,
    SUM(oi.Sales)                                                  AS TotalSales,
    SUM(oi.Profit)                                                 AS TotalProfit,
    CAST(AVG(oi.Discount) * 100 AS DECIMAL(5, 2))                  AS AvgDiscountPct,
    CAST(
        (SUM(oi.Profit) / NULLIF(SUM(oi.Sales), 0)) * 100
        AS DECIMAL(6, 2)
    )                                                              AS ProfitMarginPct,
    SUM(CASE WHEN oi.Profit < 0 THEN 1 ELSE 0 END)                 AS LossMakingItems
FROM dbo.OrderItems oi
INNER JOIN dbo.Orders o
    ON oi.OrderID = o.OrderID
INNER JOIN dbo.Products p
    ON oi.ProductID = p.ProductID
INNER JOIN dbo.SubCategories sc
    ON p.SubCategoryID = sc.SubCategoryID
INNER JOIN dbo.Categories c
    ON sc.CategoryID = c.CategoryID
GROUP BY
    c.CategoryName,
    sc.SubCategoryName;
GO

-- ============================================================
-- View 3: Regional & Customer Segment Performance
-- ============================================================
CREATE OR ALTER VIEW dbo.vw_RegionalPerformance
AS
SELECT
    r.RegionName,
    l.State,
    seg.SegmentName,
    COUNT(DISTINCT o.CustomerID)                                   AS UniqueCustomers,
    COUNT(DISTINCT o.OrderID)                                      AS TotalOrders,
    SUM(oi.Sales)                                                  AS TotalSales,
    SUM(oi.Profit)                                                 AS TotalProfit,
    CAST(
        (SUM(oi.Profit) / NULLIF(SUM(oi.Sales), 0)) * 100
        AS DECIMAL(6, 2)
    )                                                              AS ProfitMarginPct
FROM dbo.Orders o
INNER JOIN dbo.OrderItems oi
    ON o.OrderID = oi.OrderID
INNER JOIN dbo.Locations l
    ON o.LocationID = l.LocationID
INNER JOIN dbo.Regions r
    ON l.RegionID = r.RegionID
INNER JOIN dbo.Customers cu
    ON o.CustomerID = cu.CustomerID
INNER JOIN dbo.Segments seg
    ON cu.SegmentID = seg.SegmentID
GROUP BY
    r.RegionName,
    l.State,
    seg.SegmentName;
GO

-- ============================================================
-- اختبار سريع للـ 3 Views
-- ============================================================
SELECT TOP 6 * FROM dbo.vw_MonthlySalesAndProfit ORDER BY OrderYear DESC, OrderMonth DESC;
SELECT * FROM dbo.vw_CategoryProfitability ORDER BY TotalProfit DESC;
SELECT TOP 10 * FROM dbo.vw_RegionalPerformance ORDER BY TotalSales DESC;