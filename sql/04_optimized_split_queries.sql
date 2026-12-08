\set ON_ERROR_STOP on
\timing on
SET search_path = lab, public;

-- Optimized application pattern:
-- 1) Fetch a page of parent orders.
-- 2) Fetch children for only those parent IDs.
-- 3) Fetch events for only those parent IDs.
-- Application code assembles the relationships by order_id.
--
-- Use the same page size in all three statements.
-- The page is materialized as a temporary table to make the lab repeatable.

DROP TABLE IF EXISTS page_orders;
CREATE TEMP TABLE page_orders ON COMMIT PRESERVE ROWS AS
SELECT
    order_id,
    customer_id,
    status,
    created_at,
    total_amount
FROM orders
ORDER BY created_at DESC, order_id
LIMIT 1000;

ANALYZE page_orders;

-- Query A: parent page
EXPLAIN (ANALYZE, BUFFERS, SETTINGS, SUMMARY, TIMING OFF)
SELECT *
FROM page_orders
ORDER BY created_at DESC, order_id;

-- Query B: all items for the selected page
EXPLAIN (ANALYZE, BUFFERS, SETTINGS, SUMMARY, TIMING OFF)
SELECT i.*
FROM order_items i
JOIN page_orders p USING (order_id)
ORDER BY i.order_id, i.item_id;

-- Query C: all events for the selected page
EXPLAIN (ANALYZE, BUFFERS, SETTINGS, SUMMARY, TIMING OFF)
SELECT e.*
FROM order_events e
JOIN page_orders p USING (order_id)
ORDER BY e.order_id, e.event_id;

-- Expected logical result sizes:
-- 1,000 parent rows + 3,000 item rows + 2,000 event rows.
-- Compare with 6,000 rows in a single joined result for the same 1,000 orders.
