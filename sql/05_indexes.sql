/*
    05_indexes.sql

    Targeted nonclustered covering indexes for the report access pattern.
    Each index exists for a named query need; see docs/indexing-strategy.md
    for the reasoning and the write-cost trade-off of each one.
*/
USE EquipmentServiceTuningLab;
GO

/* Main report path: date range first (always supplied), status second.
   INCLUDE carries every ServiceOrders column the report returns so the
   query never needs a key lookup back to the clustered index. */
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_ServiceOrders_OpenedAt_Status'
                 AND object_id = OBJECT_ID(N'dbo.ServiceOrders'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_ServiceOrders_OpenedAt_Status
        ON dbo.ServiceOrders (OpenedAt DESC, StatusCode)
        INCLUDE (OrderNumber, CustomerId, EquipmentId, OrderType,
                 Priority, CompletedAt, LaborHours, PartsCost);
END;
GO

/* Region / customer filtering and display columns. */
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_Customers_Region_CustomerCode'
                 AND object_id = OBJECT_ID(N'dbo.Customers'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_Customers_Region_CustomerCode
        ON dbo.Customers (Region, CustomerCode)
        INCLUDE (CustomerName);
END;
GO

/* Equipment lookup by customer, with display columns covered. */
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_Equipment_Customer'
                 AND object_id = OBJECT_ID(N'dbo.Equipment'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_Equipment_Customer
        ON dbo.Equipment (CustomerId)
        INCLUDE (SerialNumber, ModelCode);
END;
GO

/* Child aggregation for the (at most 500) returned orders. */
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_ServiceOrderEvents_Order'
                 AND object_id = OBJECT_ID(N'dbo.ServiceOrderEvents'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_ServiceOrderEvents_Order
        ON dbo.ServiceOrderEvents (ServiceOrderId)
        INCLUDE (EventType, EventAt);
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_PartsUsage_Order'
                 AND object_id = OBJECT_ID(N'dbo.PartsUsage'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_PartsUsage_Order
        ON dbo.PartsUsage (ServiceOrderId)
        INCLUDE (Quantity, UnitCost);
END;
GO
