/*
    03_slow_stored_procedure.sql

    Baseline reporting procedure. The anti-patterns below are intentional
    and annotated; they are common in real legacy reporting code:

      1. CONVERT(date, OpenedAt) makes the date filter non-sargable.
      2. UPPER() on the Region column defeats index seeks.
      3. Leading-wildcard LIKE on CustomerCode prevents a seek.
      4. Joining event/parts child tables before filtering multiplies
         rows; DISTINCT then hides the duplicates at extra cost.
      5. Correlated subqueries repeat child-table work per row.
      6. A scalar function is called repeatedly for a simple label.
*/
USE EquipmentServiceTuningLab;
GO

CREATE OR ALTER FUNCTION dbo.fn_PriorityLabel (@Priority varchar(10))
RETURNS varchar(30)
AS
BEGIN
    RETURN CASE @Priority
        WHEN 'Critical' THEN 'P1 - Critical'
        WHEN 'High'     THEN 'P2 - High'
        WHEN 'Normal'   THEN 'P3 - Normal'
        ELSE 'P4 - Low'
    END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_GetServiceOrderReport_Slow
    @FromDate     date,
    @ToDate       date,
    @StatusCode   varchar(20) = NULL,
    @Region       varchar(30) = NULL,
    @CustomerCode varchar(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT DISTINCT TOP (500)
        so.OrderNumber,
        c.CustomerCode,
        c.CustomerName,
        c.Region,
        e.SerialNumber,
        e.ModelCode,
        so.OrderType,
        dbo.fn_PriorityLabel(so.Priority) AS PriorityLabel,
        so.StatusCode,
        so.OpenedAt,
        so.CompletedAt,
        so.LaborHours,
        so.PartsCost,
        (SELECT COUNT(*)
           FROM dbo.ServiceOrderEvents AS ev
          WHERE ev.ServiceOrderId = so.ServiceOrderId) AS EventCount,
        (SELECT ISNULL(SUM(pu.Quantity * pu.UnitCost), 0)
           FROM dbo.PartsUsage AS pu
          WHERE pu.ServiceOrderId = so.ServiceOrderId) AS PartsUsageCost
    FROM dbo.ServiceOrders AS so
    INNER JOIN dbo.Customers AS c
        ON c.CustomerId = so.CustomerId
    INNER JOIN dbo.Equipment AS e
        ON e.EquipmentId = so.EquipmentId
    LEFT JOIN dbo.ServiceOrderEvents AS ev
        ON ev.ServiceOrderId = so.ServiceOrderId
    LEFT JOIN dbo.PartsUsage AS pu
        ON pu.ServiceOrderId = so.ServiceOrderId
    WHERE CONVERT(date, so.OpenedAt) BETWEEN @FromDate AND @ToDate
      AND (@StatusCode IS NULL OR so.StatusCode = @StatusCode)
      AND (@Region IS NULL OR UPPER(c.Region) = UPPER(@Region))
      AND (@CustomerCode IS NULL OR c.CustomerCode LIKE '%' + @CustomerCode + '%')
    ORDER BY so.OpenedAt DESC;
END;
GO
