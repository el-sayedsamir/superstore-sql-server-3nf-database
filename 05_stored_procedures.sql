USE SuperstoreDB;
GO

-- ============================================================
-- Procedure 1: Search Customer Order History
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.sp_GetCustomerOrderHistory
    @CustomerID   VARCHAR(20)   = NULL,
    @CustomerName NVARCHAR(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @CustomerID IS NULL AND @CustomerName IS NULL
    BEGIN
        THROW 50001, 'Please provide either @CustomerID or @CustomerName.', 1;
    END

    -- Result Set 1: ملخص إجمالي للعميل
    SELECT
        cu.CustomerID,
        cu.CustomerName,
        seg.SegmentName,
        COUNT(DISTINCT o.OrderID)  AS TotalOrders,
        SUM(oi.Quantity)           AS TotalUnits,
        SUM(oi.Sales)              AS TotalSales,
        SUM(oi.Profit)             AS TotalProfit,
        MIN(o.OrderDate)           AS FirstOrderDate,
        MAX(o.OrderDate)           AS LastOrderDate
    FROM dbo.Customers cu
    INNER JOIN dbo.Segments seg
        ON cu.SegmentID = seg.SegmentID
    INNER JOIN dbo.Orders o
        ON cu.CustomerID = o.CustomerID
    INNER JOIN dbo.OrderItems oi
        ON o.OrderID = oi.OrderID
    WHERE (@CustomerID   IS NULL OR cu.CustomerID = @CustomerID)
      AND (@CustomerName IS NULL OR cu.CustomerName LIKE '%' + @CustomerName + '%')
    GROUP BY cu.CustomerID, cu.CustomerName, seg.SegmentName;

    -- Result Set 2: تفاصيل طلبات العميل
    SELECT
        o.OrderID,
        o.OrderDate,
        o.ShipDate,
        sm.ShipModeName,
        l.City,
        l.State,
        p.ProductID,
        p.ProductName,
        c.CategoryName,
        oi.Quantity,
        oi.Discount,
        oi.Sales,
        oi.Profit
    FROM dbo.Customers cu
    INNER JOIN dbo.Orders o
        ON cu.CustomerID = o.CustomerID
    INNER JOIN dbo.ShipModes sm
        ON o.ShipModeID = sm.ShipModeID
    INNER JOIN dbo.Locations l
        ON o.LocationID = l.LocationID
    INNER JOIN dbo.OrderItems oi
        ON o.OrderID = oi.OrderID
    INNER JOIN dbo.Products p
        ON oi.ProductID = p.ProductID
    INNER JOIN dbo.SubCategories sc
        ON p.SubCategoryID = sc.SubCategoryID
    INNER JOIN dbo.Categories c
        ON sc.CategoryID = c.CategoryID
    WHERE (@CustomerID   IS NULL OR cu.CustomerID = @CustomerID)
      AND (@CustomerName IS NULL OR cu.CustomerName LIKE '%' + @CustomerName + '%')
    ORDER BY o.OrderDate DESC, o.OrderID;
END;
GO

-- ============================================================
-- Procedure 2: Sales & Profit Analysis by Date Range (+ Optional Region)
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.sp_GetSalesReportByDateRange
    @StartDate  DATE,
    @EndDate    DATE,
    @RegionName NVARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @StartDate > @EndDate
    BEGIN
        THROW 50002, '@StartDate cannot be greater than @EndDate.', 1;
    END

    -- Result Set 1: ملخص الـ KPIs للفترة المختارة
    SELECT
        @StartDate                             AS StartDate,
        @EndDate                               AS EndDate,
        ISNULL(@RegionName, 'All Regions')     AS RegionFilter,
        COUNT(DISTINCT o.OrderID)              AS TotalOrders,
        COUNT(DISTINCT o.CustomerID)           AS UniqueCustomers,
        SUM(oi.Quantity)                       AS TotalUnitsSold,
        SUM(oi.Sales)                          AS TotalSales,
        SUM(oi.Profit)                         AS TotalProfit,
        CAST(
            (SUM(oi.Profit) / NULLIF(SUM(oi.Sales), 0)) * 100
            AS DECIMAL(6, 2)
        )                                      AS ProfitMarginPct
    FROM dbo.Orders o
    INNER JOIN dbo.OrderItems oi
        ON o.OrderID = oi.OrderID
    INNER JOIN dbo.Locations l
        ON o.LocationID = l.LocationID
    INNER JOIN dbo.Regions r
        ON l.RegionID = r.RegionID
    WHERE o.OrderDate BETWEEN @StartDate AND @EndDate
      AND (@RegionName IS NULL OR r.RegionName = @RegionName);

    -- Result Set 2: تفصيل المبيعات والأرباح حسب التصنيف في نفس الفترة
    SELECT
        c.CategoryName,
        sc.SubCategoryName,
        COUNT(DISTINCT o.OrderID)              AS TotalOrders,
        SUM(oi.Quantity)                       AS TotalUnitsSold,
        SUM(oi.Sales)                          AS TotalSales,
        SUM(oi.Profit)                         AS TotalProfit,
        CAST(
            (SUM(oi.Profit) / NULLIF(SUM(oi.Sales), 0)) * 100
            AS DECIMAL(6, 2)
        )                                      AS ProfitMarginPct
    FROM dbo.Orders o
    INNER JOIN dbo.OrderItems oi
        ON o.OrderID = oi.OrderID
    INNER JOIN dbo.Locations l
        ON o.LocationID = l.LocationID
    INNER JOIN dbo.Regions r
        ON l.RegionID = r.RegionID
    INNER JOIN dbo.Products p
        ON oi.ProductID = p.ProductID
    INNER JOIN dbo.SubCategories sc
        ON p.SubCategoryID = sc.SubCategoryID
    INNER JOIN dbo.Categories c
        ON sc.CategoryID = c.CategoryID
    WHERE o.OrderDate BETWEEN @StartDate AND @EndDate
      AND (@RegionName IS NULL OR r.RegionName = @RegionName)
    GROUP BY c.CategoryName, sc.SubCategoryName
    ORDER BY TotalSales DESC;
END;
GO

-- ============================================================
-- اختبار الـ 2 Stored Procedures
-- ============================================================
DECLARE @SampleCustomerID VARCHAR(20) = (SELECT TOP 1 CustomerID FROM dbo.Customers ORDER BY CustomerID);
EXEC dbo.sp_GetCustomerOrderHistory @CustomerID = @SampleCustomerID;

EXEC dbo.sp_GetSalesReportByDateRange
    @StartDate  = '2025-01-01',
    @EndDate    = '2025-12-31',
    @RegionName = 'West';