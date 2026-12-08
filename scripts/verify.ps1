$ErrorActionPreference = "Stop"
docker exec pg17-orm-lab psql -U postgres -d orm_lab -X -P pager=off -c @"
SELECT 'orders' AS table_name, COUNT(*) AS rows FROM lab.orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM lab.order_items
UNION ALL
SELECT 'order_events', COUNT(*) FROM lab.order_events;

SELECT current_setting('work_mem') AS work_mem,
       current_setting('shared_buffers') AS shared_buffers;

SELECT pg_size_pretty(pg_database_size(current_database())) AS database_size;
"@
