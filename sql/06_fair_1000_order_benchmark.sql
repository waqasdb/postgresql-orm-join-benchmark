
-- ============================================================
-- WaqasDB PostgreSQL 17 ORM JOIN vs SPLIT QUERY BENCHMARK
-- Fair comparison: identical page of 1,000 orders
-- ============================================================

\set ON_ERROR_STOP on
\timing on

SET search_path = lab, public;

-- Keep the lab's intended memory configuration.
SHOW work_mem;

-- ------------------------------------------------------------
-- STEP 1: Materialize one consistent page for both approaches
-- ------------------------------------------------------------

DROP TABLE IF EXISTS benchmark_page_orders;

CREATE TEMP TABLE benchmark_page_orders AS
SELECT order_id, created_at
FROM orders
ORDER BY created_at DESC, order_id
LIMIT 1000;

ANALYZE benchmark_page_orders;

\echo ''
\echo '===== PAGE VALIDATION ====='

SELECT COUNT(*) AS page_order_count
FROM benchmark_page_orders;

-- ============================================================
-- APPROACH A: ONE QUERY WITH TWO LEFT JOINS
-- ============================================================

\echo ''
\echo '===== APPROACH A: NESTED RELATION JOIN ====='

EXPLAIN (
    ANALYZE,
    BUFFERS,
    SETTINGS,
    SUMMARY,
    TIMING OFF
)
SELECT
    o.order_id,
    o.created_at,
    i.item_id,
    e.event_id
FROM benchmark_page_orders p
JOIN orders o
    ON o.order_id = p.order_id
LEFT JOIN order_items i
    ON i.order_id = o.order_id
LEFT JOIN order_events e
    ON e.order_id = o.order_id
ORDER BY
    o.created_at DESC,
    o.order_id,
    i.item_id,
    e.event_id;

-- ============================================================
-- APPROACH B: THREE SEPARATE QUERIES
-- ============================================================

\echo ''
\echo '===== APPROACH B1: PARENT ORDERS ====='

EXPLAIN (
    ANALYZE,
    BUFFERS,
    SETTINGS,
    SUMMARY,
    TIMING OFF
)
SELECT
    o.order_id,
    o.created_at
FROM benchmark_page_orders p
JOIN orders o
    ON o.order_id = p.order_id
ORDER BY
    o.created_at DESC,
    o.order_id;

\echo ''
\echo '===== APPROACH B2: ORDER ITEMS ====='

EXPLAIN (
    ANALYZE,
    BUFFERS,
    SETTINGS,
    SUMMARY,
    TIMING OFF
)
SELECT
    i.order_id,
    i.item_id
FROM benchmark_page_orders p
JOIN order_items i
    ON i.order_id = p.order_id
ORDER BY
    i.order_id,
    i.item_id;

\echo ''
\echo '===== APPROACH B3: ORDER EVENTS ====='

EXPLAIN (
    ANALYZE,
    BUFFERS,
    SETTINGS,
    SUMMARY,
    TIMING OFF
)
SELECT
    e.order_id,
    e.event_id
FROM benchmark_page_orders p
JOIN order_events e
    ON e.order_id = p.order_id
ORDER BY
    e.order_id,
    e.event_id;

-- ============================================================
-- STEP 3: LOGICAL ROW COUNT VALIDATION
-- ============================================================

\echo ''
\echo '===== RESULT CARDINALITY VALIDATION ====='

SELECT
    (SELECT COUNT(*)
     FROM benchmark_page_orders) AS parent_orders,

    (SELECT COUNT(*)
     FROM benchmark_page_orders p
     JOIN order_items i
       ON i.order_id = p.order_id) AS item_rows,

    (SELECT COUNT(*)
     FROM benchmark_page_orders p
     JOIN order_events e
       ON e.order_id = p.order_id) AS event_rows,

    (SELECT COUNT(*)
     FROM benchmark_page_orders p
     JOIN orders o
       ON o.order_id = p.order_id
     LEFT JOIN order_items i
       ON i.order_id = o.order_id
     LEFT JOIN order_events e
       ON e.order_id = o.order_id) AS joined_rows;

\echo ''
\echo '===== BENCHMARK COMPLETE ====='
