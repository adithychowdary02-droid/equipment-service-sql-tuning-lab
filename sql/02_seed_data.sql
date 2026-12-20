/*
    02_seed_data.sql
    Deterministic synthetic data. No real customers, equipment, or orders.

    Volumes: 500 customers, 50 technicians, 2,000 equipment units,
    60,000 service orders spread over roughly two years, plus child
    rows in ServiceOrderEvents and PartsUsage.
*/
USE EquipmentServiceTuningLab;
GO

SET NOCOUNT ON;
GO

/* Customers ---------------------------------------------------------- */
;WITH n AS
(
    SELECT TOP (500) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS i
    FROM sys.all_objects AS a
    CROSS JOIN sys.all_objects AS b
)
INSERT INTO dbo.Customers (CustomerCode, CustomerName, Region)
SELECT
    'CUST-' + RIGHT('00000' + CAST(i AS varchar(10)), 5),
    N'Synthetic Customer ' + CAST(i AS nvarchar(10)),
    CASE i % 5
        WHEN 0 THEN 'Midwest'
        WHEN 1 THEN 'Northeast'
        WHEN 2 THEN 'Southeast'
        WHEN 3 THEN 'Southwest'
        ELSE 'West'
    END
FROM n;
GO

/* Technicians -------------------------------------------------------- */
;WITH n AS
(
    SELECT TOP (50) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS i
    FROM sys.all_objects AS a
    CROSS JOIN sys.all_objects AS b
)
INSERT INTO dbo.Technicians (TechnicianCode, FullName, HomeRegion)
SELECT
    'TECH-' + RIGHT('000' + CAST(i AS varchar(10)), 3),
    N'Technician ' + CAST(i AS nvarchar(10)),
    CASE i % 5
        WHEN 0 THEN 'Midwest'
        WHEN 1 THEN 'Northeast'
        WHEN 2 THEN 'Southeast'
        WHEN 3 THEN 'Southwest'
        ELSE 'West'
    END
FROM n;
GO

/* Equipment: four units per customer --------------------------------- */
INSERT INTO dbo.Equipment (SerialNumber, ModelCode, CustomerId, InstalledAt)
SELECT
    'SN-' + RIGHT('00000' + CAST(c.CustomerId AS varchar(10)), 5)
          + '-' + CAST(u.UnitNo AS varchar(10)),
    CASE (c.CustomerId + u.UnitNo) % 4
        WHEN 0 THEN 'FL-2500'
        WHEN 1 THEN 'FL-3500'
        WHEN 2 THEN 'RT-1800'
        ELSE 'WP-4500'
    END,
    c.CustomerId,
    DATEADD(day, -((c.CustomerId * 7 + u.UnitNo * 131) % 1500),
        CAST('2025-12-31' AS date))
FROM dbo.Customers AS c
CROSS JOIN (VALUES (1), (2), (3), (4)) AS u (UnitNo);
GO

/* Service orders ----------------------------------------------------- */
;WITH n AS
(
    SELECT TOP (60000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS i
    FROM sys.all_objects AS a
    CROSS JOIN sys.all_objects AS b
)
INSERT INTO dbo.ServiceOrders
(
    OrderNumber, CustomerId, EquipmentId, TechnicianId,
    OrderType, Priority, StatusCode, OpenedAt, CompletedAt,
    LaborHours, PartsCost
)
SELECT
    'SO-' + RIGHT('0000000' + CAST(i AS varchar(10)), 7),
    e.CustomerId,              -- order customer always owns the equipment
    e.EquipmentId,
    (i % 50) + 1,
    CASE i % 4
        WHEN 0 THEN 'Preventive'
        WHEN 1 THEN 'Repair'
        WHEN 2 THEN 'Inspection'
        ELSE 'Warranty'
    END,
    CASE
        WHEN i % 20 = 0 THEN 'Critical'
        WHEN i % 5 = 0 THEN 'High'
        WHEN i % 3 = 0 THEN 'Low'
        ELSE 'Normal'
    END,
    CASE
        WHEN i % 10 IN (0, 1) THEN 'Open'
        WHEN i % 10 IN (2, 3) THEN 'InProgress'
        WHEN i % 10 = 4 THEN 'Cancelled'
        ELSE 'Completed'
    END,
    DATEADD(minute, i % 1440,
        DATEADD(day, -(i % 730), CAST('2025-12-31' AS datetime2(0)))),
    CASE
        WHEN i % 10 >= 5
            THEN DATEADD(hour, (i % 72) + 1,
                DATEADD(minute, i % 1440,
                    DATEADD(day, -(i % 730), CAST('2025-12-31' AS datetime2(0)))))
        ELSE NULL
    END,
    CAST((i % 16) * 0.5 AS decimal(6,2)),
    CAST((i % 40) * 12.75 AS decimal(10,2))
FROM n
INNER JOIN dbo.Equipment AS e
    ON e.EquipmentId = (i % 2000) + 1;
GO

/* Order events: two per order ---------------------------------------- */
INSERT INTO dbo.ServiceOrderEvents (ServiceOrderId, EventType, EventAt, Notes)
SELECT
    so.ServiceOrderId,
    ev.EventType,
    DATEADD(hour, ev.HourOffset, so.OpenedAt),
    N'Synthetic event'
FROM dbo.ServiceOrders AS so
CROSS APPLY (VALUES ('Created', 0), ('Assigned', 2)) AS ev (EventType, HourOffset);
GO

/* Parts usage: roughly two of every three orders ---------------------- */
INSERT INTO dbo.PartsUsage (ServiceOrderId, PartCode, Quantity, UnitCost, UsedAt)
SELECT
    so.ServiceOrderId,
    'PART-' + RIGHT('0000' + CAST((so.ServiceOrderId % 250) AS varchar(10)), 4),
    (so.ServiceOrderId % 4) + 1,
    CAST(15 + (so.ServiceOrderId % 30) * 4.5 AS decimal(10,2)),
    DATEADD(hour, 5, so.OpenedAt)
FROM dbo.ServiceOrders AS so
WHERE so.ServiceOrderId % 3 <> 0;
GO

SELECT
    (SELECT COUNT(*) FROM dbo.Customers)        AS Customers,
    (SELECT COUNT(*) FROM dbo.Equipment)        AS Equipment,
    (SELECT COUNT(*) FROM dbo.ServiceOrders)    AS ServiceOrders,
    (SELECT COUNT(*) FROM dbo.ServiceOrderEvents) AS ServiceOrderEvents,
    (SELECT COUNT(*) FROM dbo.PartsUsage)       AS PartsUsage;
GO
