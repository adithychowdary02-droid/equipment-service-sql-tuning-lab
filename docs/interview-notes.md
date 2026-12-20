# Interview notes — explaining this project

## 60-second pitch

"I built a SQL Server tuning lab around an equipment service operation —
customers, installed equipment, service orders, events, and parts usage.
The reporting stored procedure starts with the anti-patterns I see in
legacy code: a `CONVERT` on the date column that makes the filter
non-sargable, `UPPER()` on a filtered column, a leading-wildcard `LIKE`,
joins to child tables before filtering that multiply rows, and `DISTINCT`
hiding the duplicates. I measured it with actual execution plans and
`STATISTICS IO`, then rewrote it with a sargable half-open date range,
exact-match predicates, selecting the target orders before aggregating
child tables, and targeted covering indexes. The before/after logical
reads and plan shapes are documented in the repo."

## Questions you should be ready for

**What does "sargable" mean?**
Search-ARGument-ABLE: the predicate is written so SQL Server can seek an
index. Wrapping the column in a function — `CONVERT(date, OpenedAt)`,
`UPPER(Region)` — prevents a seek. Rewrite so the column stands alone and
the computation happens on the parameter side.

**Why a half-open date range instead of `BETWEEN`?**
`OpenedAt >= @From AND OpenedAt < @DayAfterTo` handles any time component
correctly, avoids end-of-day precision bugs (`23:59:59.999`), and stays
sargable. `BETWEEN` with dates silently drops rows after midnight on the
last day when the column is `datetime2`.

**Why not just add indexes and keep the slow query?**
Indexes cannot fix a non-sargable predicate or row multiplication. The
rewrite and the indexes solve different halves of the problem; either
alone leaves performance on the table.

**Why `OPTION (RECOMPILE)`?**
Optional filters (`@Status IS NULL OR Status = @Status`) force one cached
plan for all combinations. Recompiling lets each call get a plan for its
actual parameters. The cost is compile time per call, which is fine for a
report and wrong for a procedure called thousands of times a minute.

**How did you measure improvement?**
Same instance, same parameters, same data. Logical reads from
`STATISTICS IO` as the primary signal, CPU/elapsed from `STATISTICS TIME`,
and plan shape — seeks vs scans, sorts, lookups. Second run reported to
exclude compile and cold cache.

**What are the trade-offs of covering indexes?**
Fewer key lookups and faster reads, paid for with storage and slower
writes. Every index in the lab maps to a named access pattern, and I
documented why low-cardinality columns like `Priority` got no index.

**What would you do differently in production?**
Check `sys.dm_db_index_usage_stats` and Query Store before designing
anything, watch parameter sniffing across date ranges, confirm statistics
are maintained, and avoid `NOLOCK` as a reflex — discuss snapshot
isolation and reporting replicas with the team instead.
