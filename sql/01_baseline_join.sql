\set ON_ERROR_STOP on
\timing on
SET search_path = lab, public;

-- Baseline: two independent one-to-many LEFT JOINs.
-- Each order has 3 items and 2 events, so each order contributes 6 joined rows.
-- Across 1M orders, expected output cardinality is 6M rows.
-- EXPLAIN ANALYZE executes the query but does not send its result rows to the client.

EXPLAIN (
    ANALYZE,
    BUFFERS,
    SETTINGS,
    SUMMARY,
    TIMING OFF
)
SELECT
    o.order_id,
    o.customer_id,
    o.status,
    o.created_at,
    o.total_amount,
    i.item_id,
    i.product_id,
    i.quantity,
    i.unit_price,
    e.event_id,
    e.event_type,
    e.event_at
FROM orders AS o
LEFT JOIN order_items AS i
    ON i.order_id = o.order_id
LEFT JOIN order_events AS e
    ON e.order_id = o.order_id
ORDER BY
    o.created_at DESC,
    o.order_id,
    i.item_id,
    e.event_id;
