# Performance analysis

## Approach

1. **Measure first.** Run `04_baseline_measurement.sql` with the actual
   execution plan enabled. Record logical reads, CPU, and elapsed time.
   Logical reads are the most stable signal — elapsed time moves with
   cache state and machine load.
2. **Read the plan, not just the clock.** Find the operators consuming the
   most cost and the widest arrows (most rows). In the slow version, look
   for scans on `ServiceOrders`, a sort/`DISTINCT`, and child-table work
   happening before the result is reduced to 500 rows.
3. **Name the root causes.** Non-sargable predicates, row multiplication
   from early child joins, repeated scalar-function calls, correlated
   subqueries, and missing indexes for the access pattern.
4. **Change one class of thing at a time** when you want clean attribution:
   rewrite the query, re-measure; add indexes, re-measure. This lab ships
   both together for brevity, but the measurement scripts make it easy to
   split.
5. **Compare on the same instance, same parameters, same data.** Record
   the numbers in the README results table.

## Measurement checklist

- [ ] Actual execution plan captured for both versions
- [ ] `STATISTICS IO` logical reads recorded per table
- [ ] `STATISTICS TIME` CPU and elapsed recorded
- [ ] Row counts verified identical between versions (same contract)
- [ ] Second run taken (first run includes compile and cold cache)
- [ ] Notes on plan shape: seeks vs scans, sorts, spools, lookups

## Why the rewrite helps

- **Sargable date range** — `OpenedAt >= @From AND OpenedAt < @ToExclusive`
  can seek `IX_ServiceOrders_OpenedAt_Status`; `CONVERT(date, OpenedAt)`
  cannot.
- **Filter before you fan out** — selecting the top 500 orders first means
  event/parts aggregation runs at most 500 times against indexed child
  tables, instead of joining every child row and deduplicating after.
- **No `DISTINCT`** — duplicates are prevented by query shape, not sorted
  away after the fact.
- **Inline `CASE`** — removes per-row scalar-function overhead.
- **`OPTION (RECOMPILE)`** — optional parameters (`@StatusCode IS NULL OR
  ...`) otherwise force one cached plan to serve every combination.
  Recompiling per call is a deliberate trade for a reporting procedure;
  measure compile time in `STATISTICS TIME` output and decide with data.

## What I would check next in production

- Parameter sniffing behavior across very different date ranges
- Index fragmentation and statistics freshness on `ServiceOrders`
- Whether the report really needs `TOP (500)` or proper paging
- Blocking/locking impact if the report runs during business hours
  (snapshot isolation vs `NOLOCK` trade-offs — never `NOLOCK` by default)
