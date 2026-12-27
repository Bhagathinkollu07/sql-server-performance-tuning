# SQL Server Performance Optimization – E-Commerce Database

A hands-on SQL Server tuning project. It builds an e-commerce database with about 1M orders, runs five slow queries that show common problems, then fixes them with indexes and query rewrites and measures the difference.

## What's inside

| File | What it does |
|---|---|
| `sql/01_create_schema.sql` | Database `ShopPerf`: Customers, Products, Orders, OrderItems, AuditLog with keys and constraints. Turns on Query Store. |
| `sql/02_generate_data.sql` | Set-based synthetic data: 200K customers, 2K products, 1M orders, ~2.5M order items |
| `sql/03_procedures_functions_triggers.sql` | Stored procedures for common lookups, an inline table-valued function, a scalar function, and an audit trigger on order status changes |
| `sql/04_baseline_slow_queries.sql` | 5 "before" queries |
| `sql/05_indexes_and_rewrites.sql` | Indexes and the rewritten "after" queries |
| `sql/06_measure.sql` | Runs each query 5 times and stores elapsed time, CPU time and logical reads |
| `sql/07_query_store_and_dmvs.sql` | Finds slow queries with Query Store and DMVs, missing indexes, and index usage |
| `results/benchmark_results.md` | Before/after results table |

## The five problems and fixes

| # | Problem | Fix |
|---|---|---|
| Q1 | `WHERE YEAR(OrderDate) = 2025` – a function on the column means no index seek | Date range `OrderDate >= '2025-06-01' AND OrderDate < '2025-07-01'` + index |
| Q2 | Lookup by `OrderNumber`, which has no index | Unique index on `OrderNumber` |
| Q3 | Customer order history, no index on the `CustomerID` foreign key | Index on `(CustomerID, OrderDate DESC)` with included columns; also removes the sort |
| Q4 | Scalar function called once per row | Set-based `CROSS APPLY` |
| Q5 | `ISNULL()` and `CONVERT()` on filter columns | Plain predicates on raw columns + covering indexes |

## How to run

1. Install SQL Server Developer Edition (free) and SSMS.
2. Run `01` and `02`, then `03`.
3. Run `06_measure.sql` with `@Phase = 'before'`.
4. Run `05_indexes_and_rewrites.sql`.
5. Run `06_measure.sql` again with `@Phase = 'after'` (use the query text from `05`).
6. Copy the summary into `results/benchmark_results.md` and save the execution plans.

Turn on **Include Actual Execution Plan** (Ctrl+M) in SSMS to see scans change into seeks.

## Skills shown

T-SQL, relational design, stored procedures, functions, triggers, execution plans, indexing (covering, composite, unique), SARGable predicates, Query Store, DMVs.
