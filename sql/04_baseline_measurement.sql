/*
    04_baseline_measurement.sql

    In SSMS, enable Query -> Include Actual Execution Plan (Ctrl+M)
    before running this script. Record from the Messages tab:
      - logical reads per table (STATISTICS IO)
      - CPU time and elapsed time (STATISTICS TIME)
    Also note plan shape: scans vs seeks, DISTINCT/sort operators,
    and where child-table work happens relative to filtering.
*/
USE EquipmentServiceTuningLab;
GO

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

EXEC dbo.usp_GetServiceOrderReport_Slow
    @FromDate   = '2025-12-01',
    @ToDate     = '2025-12-31',
    @StatusCode = 'Completed',
    @Region     = 'Midwest';
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO
