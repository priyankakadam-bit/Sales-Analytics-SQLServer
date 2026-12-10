/* =============================================================================
   03_indexes.sql
   Indexes that support the joins and date filters used in the analysis.
========= */
USE SalesDB;
GO

-- Customer-level analysis (CLV, RFM, cohorts) joins Orders on CustomerID
CREATE NONCLUSTERED INDEX IX_Orders_CustomerID
    ON dbo.Orders (CustomerID) INCLUDE (OrderDate, Status);

-- Most queries filter Status = 'Completed' and group by date
CREATE NONCLUSTERED INDEX IX_Orders_Status_Date
    ON dbo.Orders (Status, OrderDate) INCLUDE (CustomerID);

-- Product / category revenue and basket analysis
CREATE NONCLUSTERED INDEX IX_OrderItems_ProductID
    ON dbo.OrderItems (ProductID) INCLUDE (OrderID, Quantity, UnitPrice);

-- Monthly revenue groups payments by date
CREATE NONCLUSTERED INDEX IX_Payments_PaymentDate
    ON dbo.Payments (PaymentDate) INCLUDE (Amount, OrderID, Method);
GO
