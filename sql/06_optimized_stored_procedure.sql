/*
    06_optimized_stored_procedure.sql

    Same contract as the slow version (same parameters, same columns),
    with a better execution strategy:

      1. Sargable half-open date range leaves OpenedAt untouched, so the
         covering index can be seeked.
      2. Exact-match predicates; parameter types match column types, so
         no implicit conversion is applied to the columns.
      3. Target orders are selected first (TOP 500). Child tables are
         aggregated only for those orders, so no row multiplication and
         no DISTINCT.
      4. Inline CASE replaces the scalar function.
      5. OPTION (RECOMPILE) lets SQL Server compile a plan for the actual
         optional-filter combination on each call. That trades a small
         compile cost for much better plans on a reporting workload;
         it would be the wrong choice for a procedure called thousands
         of times per minute.
*/
USE EquipmentServiceTuningLab;
GO

CREATE OR ALTER PROCEDURE dbo.usp_GetServiceOrderReport_Optimized
    @FromDate     date,
    @ToDate       date,
    @StatusCode   varchar(20) = NULL,
    @Region       varchar(30) = NULL,
    @CustomerCode varchar(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @ToDateExclusive datetime2(0) =
        DATEADD(day, 1, CAST(@ToDate AS datetime2(0)));
    DECLARE @FromDateTime datetime2(0) = CAST(@FromDate AS datetime2(0));

    ;WITH SelectedOrders AS
    (
        SELECT TOP (500)
            so.ServiceOrderId,
            so.OrderNumber,
            c.CustomerCode,
            c.CustomerName,
            c.Region,
            e.SerialNumber,
            e.ModelCode,
            so.OrderType,
            so.Priority,
            so.StatusCode,
            so.OpenedAt,
            so.CompletedAt,
            so.LaborHours,
            so.PartsCost
        FROM dbo.ServiceOrders AS so
        INNER JOIN dbo.Customers AS c
            ON c.CustomerId = so.CustomerId
        INNER JOIN dbo.Equipment AS e
            ON e.EquipmentId = so.EquipmentId
        WHERE so.OpenedAt >= @FromDateTime
          AND so.OpenedAt <  @ToDateExclusive
          AND (@StatusCode   IS NULL OR so.StatusCode  = @StatusCode)
          AND (@Region       IS NULL OR c.Region       = @Region)
          AND (@CustomerCode IS NULL OR c.CustomerCode = @CustomerCode)
        ORDER BY so.OpenedAt DESC
    )
    SELECT
        s.OrderNumber,
        s.CustomerCode,
        s.CustomerName,
        s.Region,
        s.SerialNumber,
        s.ModelCode,
        s.OrderType,
        CASE s.Priority
            WHEN 'Critical' THEN 'P1 - Critical'
            WHEN 'High'     THEN 'P2 - High'
            WHEN 'Normal'   THEN 'P3 - Normal'
            ELSE 'P4 - Low'
        END AS PriorityLabel,
        s.StatusCode,
        s.OpenedAt,
        s.CompletedAt,
        s.LaborHours,
        s.PartsCost,
        ISNULL(ev.EventCount, 0)     AS EventCount,
        ISNULL(pu.PartsUsageCost, 0) AS PartsUsageCost
    FROM SelectedOrders AS s
    OUTER APPLY
    (
        SELECT COUNT(*) AS EventCount
        FROM dbo.ServiceOrderEvents AS e2
        WHERE e2.ServiceOrderId = s.ServiceOrderId
    ) AS ev
    OUTER APPLY
    (
        SELECT SUM(p2.Quantity * p2.UnitCost) AS PartsUsageCost
        FROM dbo.PartsUsage AS p2
        WHERE p2.ServiceOrderId = s.ServiceOrderId
    ) AS pu
    ORDER BY s.OpenedAt DESC
    OPTION (RECOMPILE);
END;
GO
