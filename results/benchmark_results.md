# Benchmark results

Fill this in with **your own measured numbers** from `sql/06_measure.sql`
(average of runs 2-5). Note your machine and SQL Server version, because
timings depend on hardware.

- Machine:
- SQL Server version:
- Data size: 200K customers, 2K products, 1M orders, ~2.5M order items

| Query | Problem | Fix | Before (ms) | After (ms) | Before (logical reads) | After (logical reads) |
|---|---|---|---|---|---|---|
| Q1 | `YEAR()`/`MONTH()` on OrderDate | Date range + index on OrderDate | | | | |
| Q2 | No index on OrderNumber | Unique index | | | | |
| Q3 | No index on CustomerID (foreign key) | Index (CustomerID, OrderDate DESC) | | | | |
| Q4 | Scalar function per row | Set-based CROSS APPLY + index on OrderItems.OrderID | | | | |
| Q5 | `ISNULL` / `CONVERT` on filter columns | Plain predicates + indexes | | | | |

## Execution plans

Save before/after plan screenshots in `results/plans/` (for example `q1_before.png`, `q1_after.png`).
