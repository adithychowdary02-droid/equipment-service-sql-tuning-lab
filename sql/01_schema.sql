/*
    01_schema.sql
    Schema for a material-handling equipment service operation.

    Note: only primary keys and unique constraints are created here.
    The reporting indexes are added later in 05_indexes.sql so the
    baseline measurement shows the cost of missing indexes.
*/
USE EquipmentServiceTuningLab;
GO

IF OBJECT_ID(N'dbo.PartsUsage', N'U') IS NOT NULL DROP TABLE dbo.PartsUsage;
IF OBJECT_ID(N'dbo.ServiceOrderEvents', N'U') IS NOT NULL DROP TABLE dbo.ServiceOrderEvents;
IF OBJECT_ID(N'dbo.ServiceOrders', N'U') IS NOT NULL DROP TABLE dbo.ServiceOrders;
IF OBJECT_ID(N'dbo.Equipment', N'U') IS NOT NULL DROP TABLE dbo.Equipment;
IF OBJECT_ID(N'dbo.Technicians', N'U') IS NOT NULL DROP TABLE dbo.Technicians;
IF OBJECT_ID(N'dbo.Customers', N'U') IS NOT NULL DROP TABLE dbo.Customers;
GO

CREATE TABLE dbo.Customers
(
    CustomerId   int IDENTITY(1,1) NOT NULL
        CONSTRAINT PK_Customers PRIMARY KEY,
    CustomerCode varchar(20)  NOT NULL
        CONSTRAINT UQ_Customers_CustomerCode UNIQUE,
    CustomerName nvarchar(100) NOT NULL,
    Region       varchar(30)  NOT NULL,
    CreatedAt    datetime2(0) NOT NULL
        CONSTRAINT DF_Customers_CreatedAt DEFAULT (SYSUTCDATETIME())
);
GO

CREATE TABLE dbo.Technicians
(
    TechnicianId   int IDENTITY(1,1) NOT NULL
        CONSTRAINT PK_Technicians PRIMARY KEY,
    TechnicianCode varchar(20)   NOT NULL
        CONSTRAINT UQ_Technicians_TechnicianCode UNIQUE,
    FullName       nvarchar(100) NOT NULL,
    HomeRegion     varchar(30)   NOT NULL
);
GO

CREATE TABLE dbo.Equipment
(
    EquipmentId  int IDENTITY(1,1) NOT NULL
        CONSTRAINT PK_Equipment PRIMARY KEY,
    SerialNumber varchar(30) NOT NULL
        CONSTRAINT UQ_Equipment_SerialNumber UNIQUE,
    ModelCode    varchar(30) NOT NULL,
    CustomerId   int NOT NULL
        CONSTRAINT FK_Equipment_Customers
        FOREIGN KEY REFERENCES dbo.Customers (CustomerId),
    InstalledAt  date NOT NULL
);
GO

CREATE TABLE dbo.ServiceOrders
(
    ServiceOrderId bigint IDENTITY(1,1) NOT NULL
        CONSTRAINT PK_ServiceOrders PRIMARY KEY,
    OrderNumber    varchar(20) NOT NULL
        CONSTRAINT UQ_ServiceOrders_OrderNumber UNIQUE,
    CustomerId     int NOT NULL
        CONSTRAINT FK_ServiceOrders_Customers
        FOREIGN KEY REFERENCES dbo.Customers (CustomerId),
    EquipmentId    int NOT NULL
        CONSTRAINT FK_ServiceOrders_Equipment
        FOREIGN KEY REFERENCES dbo.Equipment (EquipmentId),
    TechnicianId   int NULL
        CONSTRAINT FK_ServiceOrders_Technicians
        FOREIGN KEY REFERENCES dbo.Technicians (TechnicianId),
    OrderType      varchar(30) NOT NULL,   -- Preventive, Repair, Inspection, Warranty
    Priority       varchar(10) NOT NULL,   -- Low, Normal, High, Critical
    StatusCode     varchar(20) NOT NULL,   -- Open, InProgress, Completed, Cancelled
    OpenedAt       datetime2(0) NOT NULL,
    CompletedAt    datetime2(0) NULL,
    LaborHours     decimal(6,2) NOT NULL
        CONSTRAINT DF_ServiceOrders_LaborHours DEFAULT (0),
    PartsCost      decimal(10,2) NOT NULL
        CONSTRAINT DF_ServiceOrders_PartsCost DEFAULT (0)
);
GO

CREATE TABLE dbo.ServiceOrderEvents
(
    EventId        bigint IDENTITY(1,1) NOT NULL
        CONSTRAINT PK_ServiceOrderEvents PRIMARY KEY,
    ServiceOrderId bigint NOT NULL
        CONSTRAINT FK_ServiceOrderEvents_ServiceOrders
        FOREIGN KEY REFERENCES dbo.ServiceOrders (ServiceOrderId),
    EventType      varchar(30) NOT NULL,   -- Created, Assigned, OnSite, WaitingParts, Completed
    EventAt        datetime2(0) NOT NULL,
    Notes          nvarchar(200) NULL
);
GO

CREATE TABLE dbo.PartsUsage
(
    PartsUsageId   bigint IDENTITY(1,1) NOT NULL
        CONSTRAINT PK_PartsUsage PRIMARY KEY,
    ServiceOrderId bigint NOT NULL
        CONSTRAINT FK_PartsUsage_ServiceOrders
        FOREIGN KEY REFERENCES dbo.ServiceOrders (ServiceOrderId),
    PartCode       varchar(30) NOT NULL,
    Quantity       int NOT NULL,
    UnitCost       decimal(10,2) NOT NULL,
    UsedAt         datetime2(0) NOT NULL
);
GO
