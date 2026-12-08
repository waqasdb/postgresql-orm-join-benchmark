\set ON_ERROR_STOP on
\timing on
SET search_path = lab, public;

-- Add indexes for the split-query workload.
-- Primary keys already index orders.order_id, items.item_id, and events.event_id.
CREATE INDEX idx_orders_created_order
    ON orders (created_at DESC, order_id);

CREATE INDEX idx_order_items_order
    ON order_items (order_id);

CREATE INDEX idx_order_events_order
    ON order_events (order_id);

ANALYZE orders;
ANALYZE order_items;
ANALYZE order_events;

-- Confirm indexes.
SELECT
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'lab'
ORDER BY tablename, indexname;
