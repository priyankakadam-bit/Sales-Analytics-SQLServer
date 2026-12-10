/* =============================================================================
   02_sample_data.sql
   Generates two years (2024-2025) of realistic sales data for an online shop.
============================================================================= */
USE SalesDB;
GO

SET NOCOUNT ON;

DECLARE @StartDate DATE = '2024-01-01';
DECLARE @EndDate   DATE = '2025-12-31';
DECLARE @Days      INT  = DATEDIFF(DAY, @StartDate, @EndDate);

DECLARE @NumCustomers INT = 2000;

/* ---- 1. Calendar table: one row per day, one day at a time ------------------ */
DECLARE @d DATE = @StartDate;
WHILE @d <= @EndDate
BEGIN
    INSERT INTO dbo.DimDate ([Date], [Year], [Quarter], [Month], MonthName, MonthStart, YearMonth, [DayOfWeek], IsWeekend)
    VALUES (
        @d,
        YEAR(@d),
        DATEPART(QUARTER, @d),
        MONTH(@d),
        DATENAME(MONTH, @d),
        DATEFROMPARTS(YEAR(@d), MONTH(@d), 1),
        CONVERT(CHAR(7), @d, 126),
        DATENAME(WEEKDAY, @d),
        -- works regardless of server locale (@@DATEFIRST setting)
        CASE WHEN (DATEPART(WEEKDAY, @d) + @@DATEFIRST - 1) % 7 IN (0, 6) THEN 1 ELSE 0 END
    );
    SET @d = DATEADD(DAY, 1, @d);
END;

/* ---- 2. Products -------------------------------- */
INSERT INTO dbo.Products (ProductName, Category, Price)
VALUES
    (N'Cotton T-Shirt',           N'Clothing',      19.99),
    (N'Coffee Maker',             N'Home',          89.00),
    (N'Bestseller Novel',         N'Books',         14.99),
    (N'Yoga Mat',                 N'Sports',        29.99),
    (N'Jeans',                    N'Clothing',      59.90),
    (N'Bed Linen Set',            N'Home',          49.90),
    (N'Cookbook',                 N'Books',         24.99),
    (N'Smartphone',               N'Electronics',  699.00),
    (N'Running Shoes',            N'Sports',       119.00),
    (N'Wireless Earbuds',         N'Electronics',  129.00),
    (N'Hoodie',                   N'Clothing',      44.90),
    (N'Table Lamp',               N'Home',          39.90),
    (N'Children''s Picture Book', N'Books',         12.99),
    (N'Water Bottle',             N'Sports',        14.90),
    (N'Phone Case',               N'Electronics',   19.90),
    (N'Winter Jacket',            N'Clothing',     149.00),
    (N'Coffee Beans 1kg',         N'Home',          18.50),
    (N'Laptop',                   N'Electronics', 1099.00),
    (N'Self-Help Book',           N'Books',         16.99),
    (N'Dumbbell Set',             N'Sports',        79.00),
    (N'Laptop Sleeve',            N'Electronics',   29.90),
    (N'Sneakers',                 N'Clothing',      89.90),
    (N'Cookware Set',             N'Home',         129.00),
    (N'Science Fiction Novel',    N'Books',         13.99),
    (N'Fitness Tracker',          N'Sports',        99.00),
    (N'Smartwatch',               N'Electronics',  249.00),
    (N'Dress',                    N'Clothing',      69.90),
    (N'Throw Blanket',            N'Home',          34.90),
    (N'Travel Guide',             N'Books',         22.99),
    (N'Tennis Racket',            N'Sports',        89.00),
    (N'Bluetooth Speaker',        N'Electronics',   79.00),
    (N'Scarf',                    N'Clothing',      24.90),
    (N'Vacuum Cleaner',           N'Home',         199.00),
    (N'Tablet',                   N'Electronics',  449.00),
    (N'History Book',             N'Books',         27.99),
    (N'Cycling Helmet',           N'Sports',        59.00),
    (N'Socks (5-pack)',           N'Clothing',      12.99),
    (N'Plant Pot',                N'Home',          15.90),
    (N'Biography',                N'Books',         19.99),
    (N'Camping Tent',             N'Sports',       179.00);

/* ---- 3. Customers ------ */
DECLARE @i INT = 1;
DECLARE @r FLOAT;
DECLARE @Country NVARCHAR(50);
DECLARE @SignupDate DATE;

WHILE @i <= @NumCustomers
BEGIN
    SET @r = RAND(CHECKSUM(NEWID()));
    SET @Country = CASE
        WHEN @r < 0.40 THEN N'Germany'
        WHEN @r < 0.60 THEN N'France'
        WHEN @r < 0.80 THEN N'UK'
        WHEN @r < 0.90 THEN N'Netherlands'
        ELSE N'Spain'
    END;

    
    SET @r = RAND(CHECKSUM(NEWID()));
    SET @SignupDate = CASE
        WHEN @r < 0.20 THEN DATEADD(DAY, CAST(RAND(CHECKSUM(NEWID())) * (@Days * 0.33) AS INT), @StartDate)
        WHEN @r < 0.50 THEN DATEADD(DAY, CAST(@Days * 0.33 AS INT) + CAST(RAND(CHECKSUM(NEWID())) * (@Days * 0.33) AS INT), @StartDate)
        ELSE DATEADD(DAY, CAST(@Days * 0.66 AS INT) + CAST(RAND(CHECKSUM(NEWID())) * (@Days * 0.34) AS INT), @StartDate)
    END;

    INSERT INTO dbo.Customers (FullName, Email, Country, CreatedAt)
    VALUES (CONCAT(N'Customer ', @i), CONCAT(N'customer', @i, N'@example.com'), @Country, @SignupDate);

    SET @i = @i + 1;
END;

/* ---- 4. Orders: ~85% of customers buy, a core group buys repeatedly --------- */
DECLARE @MaxCustomerID INT = (SELECT MAX(CustomerID) FROM dbo.Customers);
DECLARE @CustCreatedAt DATE;
DECLARE @FirstOrderDate DATE;
DECLARE @RepeatCount INT;
DECLARE @j INT;
DECLARE @OrderDate DATE;
DECLARE @Status NVARCHAR(30);
DECLARE @HolidayYear INT;

SET @i = 1;
WHILE @i <= @MaxCustomerID
BEGIN
    SELECT @CustCreatedAt = CreatedAt FROM dbo.Customers WHERE CustomerID = @i;

    IF RAND(CHECKSUM(NEWID())) < 0.85   -- 85% of customers place at least one order
    BEGIN
        -- First order within 2 weeks of signing up
        SET @FirstOrderDate = DATEADD(DAY, CAST(RAND(CHECKSUM(NEWID())) * 14 AS INT), @CustCreatedAt);
        IF @FirstOrderDate > @EndDate SET @FirstOrderDate = @EndDate;

        SET @Status = CASE WHEN RAND(CHECKSUM(NEWID())) < 0.88 THEN N'Completed' ELSE N'Cancelled' END;
        INSERT INTO dbo.Orders (CustomerID, OrderDate, Status) VALUES (@i, @FirstOrderDate, @Status);

        -- Repeat orders: 10% loyal (3-10 more orders), 40% occasional (1-3 more), 50% one-time buyers
        SET @r = RAND(CHECKSUM(NEWID()));
        SET @RepeatCount = CASE
            WHEN @r < 0.10 THEN CAST(RAND(CHECKSUM(NEWID())) * 8 AS INT) + 3
            WHEN @r < 0.50 THEN CAST(RAND(CHECKSUM(NEWID())) * 3 AS INT) + 1
            ELSE 0
        END;

        SET @j = 1;
        WHILE @j <= @RepeatCount
        BEGIN
            SET @OrderDate = DATEADD(DAY, CAST(RAND(CHECKSUM(NEWID())) * 365 AS INT) + 1, @FirstOrderDate);

            -- 12% chance this repeat order lands in the Nov 15 - Dec 31 holiday window instead
            IF RAND(CHECKSUM(NEWID())) < 0.12
            BEGIN
                SET @HolidayYear = CASE WHEN RAND(CHECKSUM(NEWID())) < 0.5 THEN YEAR(@StartDate) ELSE YEAR(@EndDate) END;
                SET @OrderDate = DATEADD(DAY, CAST(RAND(CHECKSUM(NEWID())) * 46 AS INT), DATEFROMPARTS(@HolidayYear, 11, 15));
            END;

            IF @OrderDate <= @EndDate AND @OrderDate >= @FirstOrderDate
            BEGIN
                SET @Status = CASE WHEN RAND(CHECKSUM(NEWID())) < 0.88 THEN N'Completed' ELSE N'Cancelled' END;
                INSERT INTO dbo.Orders (CustomerID, OrderDate, Status) VALUES (@i, @OrderDate, @Status);
            END;

            SET @j = @j + 1;
        END;
    END;

    SET @i = @i + 1;
END;

/* ---- 5. Order items: 1-4 products per order ---------------------------------- */
DECLARE @MaxOrderID   INT = (SELECT MAX(OrderID) FROM dbo.Orders);
DECLARE @MaxProductID INT = (SELECT MAX(ProductID) FROM dbo.Products);
DECLARE @LineCount INT;
DECLARE @ProductID INT;
DECLARE @Qty INT;
DECLARE @Price DECIMAL(10,2);
DECLARE @UnitPrice DECIMAL(10,2);

SET @i = 1;
WHILE @i <= @MaxOrderID
BEGIN
    SET @LineCount = CAST(RAND(CHECKSUM(NEWID())) * 4 AS INT) + 1;  -- 1-4 lines per order
    SET @j = 1;
    WHILE @j <= @LineCount
    BEGIN
        SET @ProductID = CAST(RAND(CHECKSUM(NEWID())) * @MaxProductID AS INT) + 1;

        -- skip if this order already has this product (matches the UQ_OrderItems_Order_Product constraint)
        IF NOT EXISTS (SELECT 1 FROM dbo.OrderItems WHERE OrderID = @i AND ProductID = @ProductID)
        BEGIN
            SELECT @Price = Price FROM dbo.Products WHERE ProductID = @ProductID;

            SET @r = RAND(CHECKSUM(NEWID()));
            SET @Qty = CASE WHEN @r < 0.60 THEN 1 WHEN @r < 0.85 THEN 2 WHEN @r < 0.95 THEN 3 ELSE 4 END;

            -- 20% of lines get a 10% discount
            SET @UnitPrice = CASE WHEN RAND(CHECKSUM(NEWID())) < 0.20 THEN ROUND(@Price * 0.90, 2) ELSE @Price END;

            INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity, UnitPrice)
            VALUES (@i, @ProductID, @Qty, @UnitPrice);
        END;

        SET @j = @j + 1;
    END;

    SET @i = @i + 1;
END;

/* ---- 6. "Frequently bought together"--------------------------------- */
CREATE TABLE #Pairs (MainProduct NVARCHAR(100), AddOn NVARCHAR(100), ChancePct INT);
INSERT INTO #Pairs VALUES
    (N'Smartphone',    N'Phone Case',       50),
    (N'Laptop',        N'Laptop Sleeve',    45),
    (N'Coffee Maker',  N'Coffee Beans 1kg', 55),
    (N'Yoga Mat',      N'Water Bottle',     40),
    (N'Running Shoes', N'Socks (5-pack)',   35);

DROP TABLE IF EXISTS #Candidates;
SELECT ROW_NUMBER() OVER (ORDER BY oi.OrderID) AS rn,
       oi.OrderID, a.ProductID AS AddOnID, a.Price, pr.ChancePct
INTO #Candidates
FROM dbo.OrderItems AS oi
JOIN dbo.Products   AS m  ON m.ProductID = oi.ProductID
JOIN #Pairs         AS pr ON pr.MainProduct = m.ProductName
JOIN dbo.Products   AS a  ON a.ProductName = pr.AddOn
WHERE NOT EXISTS (SELECT 1 FROM dbo.OrderItems AS x WHERE x.OrderID = oi.OrderID AND x.ProductID = a.ProductID);

DECLARE @MaxRn INT = (SELECT ISNULL(MAX(rn), 0) FROM #Candidates);
DECLARE @OID INT, @AID INT, @APrice DECIMAL(10,2), @Chance INT;

SET @i = 1;
WHILE @i <= @MaxRn
BEGIN
    SELECT @OID = OrderID, @AID = AddOnID, @APrice = Price, @Chance = ChancePct FROM #Candidates WHERE rn = @i;

    IF RAND(CHECKSUM(NEWID())) * 100 < @Chance
       AND NOT EXISTS (SELECT 1 FROM dbo.OrderItems WHERE OrderID = @OID AND ProductID = @AID)
        INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity, UnitPrice) VALUES (@OID, @AID, 1, @APrice);

    SET @i = @i + 1;
END;

/* ---- 7. Payments: one per completed order ------------------------------------ */
DECLARE @PayDate DATE;
DECLARE @Method NVARCHAR(30);
DECLARE @OrderTotal DECIMAL(12,2);

SET @i = 1;
WHILE @i <= @MaxOrderID
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.Orders WHERE OrderID = @i AND Status = N'Completed')
    BEGIN
        SELECT @OrderDate = OrderDate FROM dbo.Orders WHERE OrderID = @i;
        SELECT @OrderTotal = SUM(Quantity * UnitPrice) FROM dbo.OrderItems WHERE OrderID = @i;

        SET @PayDate = DATEADD(DAY, CAST(RAND(CHECKSUM(NEWID())) * 4 AS INT), @OrderDate);
        IF @PayDate > @EndDate SET @PayDate = @EndDate;

        SET @r = RAND(CHECKSUM(NEWID()));
        SET @Method = CASE WHEN @r < 0.50 THEN N'Credit Card' WHEN @r < 0.80 THEN N'PayPal' ELSE N'Bank Transfer' END;

        INSERT INTO dbo.Payments (OrderID, Amount, PaymentDate, Method) VALUES (@i, @OrderTotal, @PayDate, @Method);
    END;

    SET @i = @i + 1;
END;

DROP TABLE IF EXISTS #Pairs;
DROP TABLE IF EXISTS #Candidates;

/* ---- 8. Summary ---------------------------------------------------------------- */
SELECT 'Customers'  AS TableName, COUNT(*) AS [Rows] FROM dbo.Customers  UNION ALL
SELECT 'Products',               COUNT(*)          FROM dbo.Products   UNION ALL
SELECT 'Orders',                 COUNT(*)          FROM dbo.Orders     UNION ALL
SELECT 'OrderItems',             COUNT(*)          FROM dbo.OrderItems UNION ALL
SELECT 'Payments',               COUNT(*)          FROM dbo.Payments   UNION ALL
SELECT 'DimDate',                COUNT(*)          FROM dbo.DimDate;
GO
