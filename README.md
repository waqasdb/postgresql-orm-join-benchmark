# WaqasDB PostgreSQL 17 ORM Join Explosion Lab

A reproducible PostgreSQL 17 lab for investigating row multiplication caused by ORM-generated queries that join multiple one-to-many relationships.

## Lab objective

Run PostgreSQL 17 in Docker Desktop on Windows with a 2GB container memory limit and `work_mem=4MB`. Seed six million source rows and compare:

1. A single query joining orders to both order_items and order_events.
2. A split-query application pattern that fetches a page of orders and then fetches each child collection separately.

The lab captures `EXPLAIN (ANALYZE, BUFFERS, SETTINGS, SUMMARY, TIMING OFF)` output for analysis.

## Dataset

| Table | Rows | Relationship |
|---|---:|---|
| `lab.orders` | 1,000,000 | Parent |
| `lab.order_items` | 3,000,000 | 3 items per order |
| `lab.order_events` | 2,000,000 | 2 events per order |
| **Total source rows** | **6,000,000** | |

Joining both child tables produces 3 × 2 = 6 rows per order, or 6,000,000 joined rows across the full parent table.

## Prerequisites

- Windows 10/11
- Docker Desktop with Linux containers enabled
- PowerShell 7 or Windows PowerShell
- VS Code (recommended)
- Sufficient free disk space. Allow at least 10GB for data, indexes, and temporary query files; actual use varies.

## Project structure

```text
waqasdb-postgres17-orm-join-lab/
├── .vscode/
│   └── extensions.json
├── results/
│   └── .gitkeep
├── scripts/
│   ├── start.ps1
│   ├── seed.ps1
│   ├── verify.ps1
│   ├── run-baseline.ps1
│   └── run-optimized.ps1
├── sql/
│   ├── 00_setup_and_seed.sql
│   ├── 01_baseline_join.sql
│   ├── 02_measure_join_cardinality.sql
│   ├── 03_optimized_indexes.sql
│   ├── 04_optimized_split_queries.sql
│   └── 05_cleanup.sql
├── docker-compose.yml
└── README.md
```

## 1. Start PostgreSQL

Open PowerShell in the project root:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\scripts\start.ps1
```

The Compose service configures:

| Setting | Value |
|---|---:|
| Image | `postgres:17` |
| Container memory limit | 2GB |
| CPU limit | 2 |
| Shared memory | 512MB |
| `shared_buffers` | 512MB |
| `work_mem` | 4MB |
| `maintenance_work_mem` | 128MB |
| `effective_cache_size` | 1GB |

`work_mem` is a per-operation setting, not a total query memory cap. Hash operations can use more according to `hash_mem_multiplier`; multiple plan nodes and concurrent sessions can multiply memory use. Docker's container memory limit is the outer constraint.

The lab password is for local testing only. Do not expose this container to an untrusted network.

## 2. Seed the dataset

```powershell
.\scripts\seed.ps1
```

The script drops and recreates the `lab` schema. Do not use it against any database containing data you need.

Seeding one million parent rows and five million child rows can take time. The script runs `ANALYZE` after loading the data.

## 3. Verify row counts and settings

```powershell
.\scripts\verify.ps1
```

Expected row counts:

- orders: 1,000,000
- order_items: 3,000,000
- order_events: 2,000,000

## 4. Capture the baseline execution plan

```powershell
.\scripts\run-baseline.ps1
```

The script runs the full nested-join query with `EXPLAIN ANALYZE`. It does not return the six million result rows to the client, but PostgreSQL still executes the query and performs its joins and sort.

Review `results/baseline-plan.txt` for:

- Actual versus estimated rows
- Hash batches
- Sort method, including external merge
- Sort disk usage
- Shared buffer hits and reads
- Temporary blocks read/written
- Execution time

**Safety:** This is an intentionally expensive full-dataset query. Check available disk space before running it. `log_temp_files=0` can also produce large logs. Stop the experiment if the host is under resource pressure.

## 5. Measure join cardinality

Run `sql/02_measure_join_cardinality.sql` through psql to verify the fan-out. Each order has three items and two events, so the joined result has six rows per order.

## 6. Run the optimized split-query experiment

```powershell
.\scripts\run-optimized.ps1
```

This creates indexes on the child foreign-key columns and the order pagination key, then captures three plans:

- Parent page: 1,000 orders
- Child items: 3,000 rows
- Child events: 2,000 rows

The application can assemble these collections by `order_id`. This avoids multiplying the two child collections into one joined result. The comparison is intentionally a paginated application workload, not an identical full-table workload.

## Interpreting results

Do not assume the baseline must spill to disk. The actual plan depends on Docker storage, host memory pressure, PostgreSQL planner choices, cache state, and data distribution. Record the observed plan evidence rather than claiming an outcome before testing.

Compare:
- Baseline full join output cardinality and execution time
- Hash batches and sort spills, if present
- Buffer and temporary I/O
- Optimized parent and child query plans
- Total rows transferred to the application

For a fair benchmark, run each scenario more than once, record cold/warm cache conditions, and avoid comparing one warm run against one cold run.

## Cleanup

Stop the container but preserve its data:

```powershell
docker compose down
```

Remove the container and its persistent volume (this permanently deletes the lab database):

```powershell
docker compose down -v
```

## Evidence and publication

Generated plans in `results/` are ignored by Git by default. Review them for local paths, host details, or other information before deciding whether to publish them. Prefer publishing a sanitized summary and selected plan excerpts.

## WaqasDB

PostgreSQL reliability, performance engineering, high availability, and disaster recovery consulting.

- Website: https://waqasdb.com
- Contact: consulting@waqasdb.com
