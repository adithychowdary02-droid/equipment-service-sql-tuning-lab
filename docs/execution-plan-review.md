# Execution plan review

How to capture plans: in SSMS, **Query → Include Actual Execution Plan**
(`Ctrl+M`), then run `04_baseline_measurement.sql` and
`07_after_measurement.sql`. Read plans right-to-left, top-to-bottom;
arrow thickness shows row counts.

## What to look for in the slow plan

- **Clustered Index Scan on `ServiceOrders`** — the `CONVERT(date, ...)`
  predicate cannot seek, so SQL Server reads the whole table.
- **Wide arrows out of the child joins** — joining events and parts before
  filtering multiplies rows; the plan then pays for a **Sort / Hash Match
  (Distinct)** to collapse them back.
- **Nested Loops with many executions** into the correlated subqueries —
  child work repeated per row instead of once per returned order.
- **Warnings** (yellow triangles): implicit conversions, spills, or
  missing-index suggestions. Treat missing-index hints as a starting
  point, not a design.

## What to look for in the optimized plan

- **Index Seek on `IX_ServiceOrders_OpenedAt_Status`** with a seek
  predicate on `OpenedAt` and a residual predicate only where needed.
- **Top operator** reducing rows to 500 *before* child aggregation.
- **Index Seeks on the child indexes**, executed at most 500 times.
- **No Sort for `DISTINCT`**, and ideally no Sort at all — the covering
  index already returns rows in `OpenedAt DESC` order.
- **No Key Lookups** — included columns cover the report.

## Reading the numbers

- **Logical reads** (`STATISTICS IO`): pages touched in memory. Best
  before/after signal; aim for orders-of-magnitude reduction.
- **CPU vs elapsed** (`STATISTICS TIME`): high CPU with low elapsed
  suggests parallelism; elapsed far above CPU suggests waits (I/O,
  blocking).
- **Estimated vs actual rows**: big gaps point to stale statistics or
  parameter-sniffing problems. Update statistics and re-check before
  redesigning anything.
- Run each measurement twice; report the second run so compile time and
  cold-cache reads do not distort the comparison.
