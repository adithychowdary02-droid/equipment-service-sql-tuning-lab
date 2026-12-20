/*
    07_after_measurement.sql

    Same parameters as the baseline measurement. In SSMS, enable
    Query -> Include Actual Execution Plan (Ctrl+M) first, then compare:
      - logical reads per table (STATISTICS IO)
      - CPU time and elapsed time (STATISTICS TIME)
      - plan shape: index seeks, no DISTINCT, child aggregation only
        for the returned orders
*/
USE EquipmentServiceTuningLab;
GO

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

EXEC dbo.usp_GetServiceOrderReport_Optimized
    @FromDate   = '2025-12-01',
    @ToDate     = '2025-12-31',
    @StatusCode = 'Completed',
    @Region     = 'Midwest';
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO
