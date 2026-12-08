\set ON_ERROR_STOP on
SET search_path = lab, public;

-- Demonstrate source cardinality versus joined cardinality.
SELECT
    (SELECT COUNT(*) FROM orders) AS orders,
    (SELECT COUNT(*) FROM order_items) AS items,
    (SELECT COUNT(*) FROM order_events) AS events,
    (SELECT COUNT(*)
       FROM orders o
       LEFT JOIN order_items i ON i.order_id = o.order_id
       LEFT JOIN order_events e ON e.order_id = o.order_id
    ) AS joined_rows;

-- Per-order fan-out for a sample.
SELECT
    o.order_id,
    COUNT(DISTINCT i.item_id) AS item_count,
    COUNT(DISTINCT e.event_id) AS event_count,
    COUNT(*) AS joined_rows
FROM orders o
LEFT JOIN order_items i ON i.order_id = o.order_id
LEFT JOIN order_events e ON e.order_id = o.order_id
WHERE o.order_id BETWEEN 1 AND 5
GROUP BY o.order_id
ORDER BY o.order_id;
