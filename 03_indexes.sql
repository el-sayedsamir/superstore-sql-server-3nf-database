USE SuperstoreDB;
GO

-- 1. تسريع البحث والتقارير حسب التاريخ (تقرير المبيعات خلال فترة زمنية والترند الشهري)
DROP INDEX IF EXISTS IX_Orders_OrderDate ON dbo.Orders;
CREATE NONCLUSTERED INDEX IX_Orders_OrderDate
ON dbo.Orders (OrderDate)
INCLUDE (CustomerID, ShipModeID, LocationID);

-- 2. تسريع البحث عن تاريخ طلبات عميل معين (Stored Procedure العملاء)
DROP INDEX IF EXISTS IX_Orders_CustomerID ON dbo.Orders;
CREATE NONCLUSTERED INDEX IX_Orders_CustomerID
ON dbo.Orders (CustomerID)
INCLUDE (OrderDate, ShipDate, ShipModeID, LocationID);

-- 3. تسريع تقارير المبيعات حسب المنطقة والولاية
DROP INDEX IF EXISTS IX_Orders_LocationID ON dbo.Orders;
CREATE NONCLUSTERED INDEX IX_Orders_LocationID
ON dbo.Orders (LocationID);

-- 4. Covering Index لتسريع تقارير المنتجات والتصنيفات وحساب الأرباح
DROP INDEX IF EXISTS IX_OrderItems_ProductID ON dbo.OrderItems;
CREATE NONCLUSTERED INDEX IX_OrderItems_ProductID
ON dbo.OrderItems (ProductID)
INCLUDE (Sales, Quantity, Discount, Profit);

-- 5. تسريع ربط المنتجات بالتصنيفات الفرعية
DROP INDEX IF EXISTS IX_Products_SubCategoryID ON dbo.Products;
CREATE NONCLUSTERED INDEX IX_Products_SubCategoryID
ON dbo.Products (SubCategoryID)
INCLUDE (ProductName);

-- 6. تسريع ربط العملاء بشرائحهم (Segments)
DROP INDEX IF EXISTS IX_Customers_SegmentID ON dbo.Customers;
CREATE NONCLUSTERED INDEX IX_Customers_SegmentID
ON dbo.Customers (SegmentID)
INCLUDE (CustomerName);
GO

-- التحقق من إنشاء الـ Indexes
SELECT
    OBJECT_NAME(object_id) AS Table_Name,
    name                   AS Index_Name,
    type_desc              AS Index_Type
FROM sys.indexes
WHERE name LIKE 'IX_%'
ORDER BY Table_Name, Index_Name;