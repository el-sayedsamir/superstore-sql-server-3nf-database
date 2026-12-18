USE SuperstoreDB;
GO

-- مسح الجداول بالترتيب العكسي لو حبيت تعيد تشغيل السكريبت
DROP TABLE IF EXISTS dbo.OrderItems;
DROP TABLE IF EXISTS dbo.Orders;
DROP TABLE IF EXISTS dbo.Products;
DROP TABLE IF EXISTS dbo.SubCategories;
DROP TABLE IF EXISTS dbo.Categories;
DROP TABLE IF EXISTS dbo.Locations;
DROP TABLE IF EXISTS dbo.Regions;
DROP TABLE IF EXISTS dbo.ShipModes;
DROP TABLE IF EXISTS dbo.Customers;
DROP TABLE IF EXISTS dbo.Segments;
GO

-- 1. Segments
CREATE TABLE dbo.Segments (
    SegmentID   INT IDENTITY(1,1) NOT NULL,
    SegmentName NVARCHAR(50)      NOT NULL,
    CONSTRAINT PK_Segments      PRIMARY KEY (SegmentID),
    CONSTRAINT UQ_Segments_Name UNIQUE (SegmentName)
);

-- 2. Customers
CREATE TABLE dbo.Customers (
    CustomerID   VARCHAR(20)   NOT NULL,
    CustomerName NVARCHAR(150) NOT NULL,
    SegmentID    INT           NOT NULL,
    CONSTRAINT PK_Customers          PRIMARY KEY (CustomerID),
    CONSTRAINT FK_Customers_Segments FOREIGN KEY (SegmentID) REFERENCES dbo.Segments(SegmentID)
);

-- 3. ShipModes
CREATE TABLE dbo.ShipModes (
    ShipModeID   INT IDENTITY(1,1) NOT NULL,
    ShipModeName NVARCHAR(50)      NOT NULL,
    CONSTRAINT PK_ShipModes      PRIMARY KEY (ShipModeID),
    CONSTRAINT UQ_ShipModes_Name UNIQUE (ShipModeName)
);

-- 4. Regions
CREATE TABLE dbo.Regions (
    RegionID   INT IDENTITY(1,1) NOT NULL,
    RegionName NVARCHAR(50)      NOT NULL,
    CONSTRAINT PK_Regions      PRIMARY KEY (RegionID),
    CONSTRAINT UQ_Regions_Name UNIQUE (RegionName)
);

-- 5. Locations
CREATE TABLE dbo.Locations (
    LocationID INT IDENTITY(1,1) NOT NULL,
    Country    NVARCHAR(100)     NOT NULL,
    State      NVARCHAR(100)     NOT NULL,
    City       NVARCHAR(100)     NOT NULL,
    PostalCode VARCHAR(20)       NULL, -- يقبل NULL عشان حالات Burlington, Vermont
    RegionID   INT               NOT NULL,
    CONSTRAINT PK_Locations         PRIMARY KEY (LocationID),
    CONSTRAINT FK_Locations_Regions FOREIGN KEY (RegionID) REFERENCES dbo.Regions(RegionID)
);

-- 6. Categories
CREATE TABLE dbo.Categories (
    CategoryID   INT IDENTITY(1,1) NOT NULL,
    CategoryName NVARCHAR(100)     NOT NULL,
    CONSTRAINT PK_Categories      PRIMARY KEY (CategoryID),
    CONSTRAINT UQ_Categories_Name UNIQUE (CategoryName)
);

-- 7. SubCategories
CREATE TABLE dbo.SubCategories (
    SubCategoryID   INT IDENTITY(1,1) NOT NULL,
    SubCategoryName NVARCHAR(100)     NOT NULL,
    CategoryID      INT               NOT NULL,
    CONSTRAINT PK_SubCategories            PRIMARY KEY (SubCategoryID),
    CONSTRAINT UQ_SubCategories_Name       UNIQUE (SubCategoryName),
    CONSTRAINT FK_SubCategories_Categories FOREIGN KEY (CategoryID) REFERENCES dbo.Categories(CategoryID)
);

-- 8. Products
CREATE TABLE dbo.Products (
    ProductID     VARCHAR(30)   NOT NULL,
    ProductName   NVARCHAR(255) NOT NULL,
    SubCategoryID INT           NOT NULL,
    CONSTRAINT PK_Products               PRIMARY KEY (ProductID),
    CONSTRAINT FK_Products_SubCategories FOREIGN KEY (SubCategoryID) REFERENCES dbo.SubCategories(SubCategoryID)
);

-- 9. Orders
CREATE TABLE dbo.Orders (
    OrderID    VARCHAR(30) NOT NULL,
    OrderDate  DATE        NOT NULL,
    ShipDate   DATE        NOT NULL,
    CustomerID VARCHAR(20) NOT NULL,
    ShipModeID INT         NOT NULL,
    LocationID INT         NOT NULL,
    CONSTRAINT PK_Orders           PRIMARY KEY (OrderID),
    CONSTRAINT FK_Orders_Customers FOREIGN KEY (CustomerID) REFERENCES dbo.Customers(CustomerID),
    CONSTRAINT FK_Orders_ShipModes FOREIGN KEY (ShipModeID) REFERENCES dbo.ShipModes(ShipModeID),
    CONSTRAINT FK_Orders_Locations FOREIGN KEY (LocationID) REFERENCES dbo.Locations(LocationID),
    CONSTRAINT CK_Orders_ShipDate  CHECK (ShipDate >= OrderDate)
);

-- 10. OrderItems
CREATE TABLE dbo.OrderItems (
    OrderItemID INT IDENTITY(1,1) NOT NULL,
    OrderID     VARCHAR(30)       NOT NULL,
    ProductID   VARCHAR(30)       NOT NULL,
    Sales       DECIMAL(12, 2)    NOT NULL,
    Quantity    INT               NOT NULL,
    Discount    DECIMAL(5, 2)     NOT NULL CONSTRAINT DF_OrderItems_Discount DEFAULT (0.00),
    Profit      DECIMAL(12, 2)    NOT NULL,
    CONSTRAINT PK_OrderItems                PRIMARY KEY (OrderItemID),
    CONSTRAINT FK_OrderItems_Orders         FOREIGN KEY (OrderID)   REFERENCES dbo.Orders(OrderID),
    CONSTRAINT FK_OrderItems_Products       FOREIGN KEY (ProductID) REFERENCES dbo.Products(ProductID),
    CONSTRAINT UQ_OrderItems_Order_Product  UNIQUE (OrderID, ProductID),
    CONSTRAINT CK_OrderItems_Sales          CHECK (Sales >= 0),
    CONSTRAINT CK_OrderItems_Quantity       CHECK (Quantity > 0),
    CONSTRAINT CK_OrderItems_Discount       CHECK (Discount >= 0 AND Discount <= 1)
);
GO