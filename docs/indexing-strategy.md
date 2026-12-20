# Indexing strategy

Every index below exists for a named access pattern in the report query.
Indexes are not free: each one adds storage and slows inserts/updates on
its table, so the goal is the smallest set that covers the workload.

| Index | Key columns | Included | Serves |
| --- | --- | --- | --- |
| `IX_ServiceOrders_OpenedAt_Status` | `OpenedAt DESC, StatusCode` | OrderNumber, CustomerId, EquipmentId, OrderType, Priority, CompletedAt, LaborHours, PartsCost | The always-present date range, status filter, `ORDER BY OpenedAt DESC`, and every returned order column (no key lookups) |
| `IX_Customers_Region_CustomerCode` | `Region, CustomerCode` | CustomerName | Region filter, exact customer lookup, display columns |
| `IX_Equipment_Customer` | `CustomerId` | SerialNumber, ModelCode | Equipment display columns for returned orders |
| `IX_ServiceOrderEvents_Order` | `ServiceOrderId` | EventType, EventAt | Event count per returned order |
| `IX_PartsUsage_Order` | `ServiceOrderId` | Quantity, UnitCost | Parts cost aggregation per returned order |

## Design decisions

- **Date first, status second.** The date range is always supplied; status
  is optional. Leading with the always-present predicate keeps the index
  seekable for every parameter combination. If status were always supplied
  and highly selective, `(StatusCode, OpenedAt)` would be the better order —
  that is a workload question, not a rule.
- **Covering `INCLUDE` columns** trade index size for eliminating key
  lookups. Worth it here because the report returns many order columns;
  I would not cover columns that change frequently.
- **Child-table indexes lead with the foreign key.** Aggregation happens
  per returned order, so `ServiceOrderId` is the seek column and the
  aggregated columns ride along as included columns.
- **No index on `Priority` or `OrderType`.** Low cardinality and not
  filtered on — they would cost writes without helping reads.

## Verifying the indexes are used

- In the actual execution plan, confirm **Index Seek** (not Scan) on
  `IX_ServiceOrders_OpenedAt_Status` and the child indexes.
- Check `sys.dm_db_index_usage_stats` after running the report to see
  seeks vs scans vs updates per index.
- If an index shows heavy updates and no seeks in production, it is a
  candidate for removal — indexes must earn their keep.
