\set ON_ERROR_STOP on
\timing on

-- WaqasDB PostgreSQL 17 ORM join explosion lab
-- Dataset: 1M orders + 3M items + 2M events = 6M source rows.
-- This script is intentionally destructive to objects in the orm_lab schema.

DROP SCHEMA IF EXISTS lab CASCADE;
CREATE SCHEMA lab;
SET search_path = lab, public;

CREATE TABLE orders (
    order_id      BIGINT PRIMARY KEY,
    customer_id   BIGINT NOT NULL,
    status        VARCHAR(20) NOT NULL,
    created_at    TIMESTAMP NOT NULL,
    total_amount  NUMERIC(12,2) NOT NULL
);

CREATE TABLE order_items (
    item_id       BIGINT PRIMARY KEY,
    order_id      BIGINT NOT NULL REFERENCES orders(order_id),
    product_id    BIGINT NOT NULL,
    quantity      INTEGER NOT NULL,
    unit_price    NUMERIC(10,2) NOT NULL
);

CREATE TABLE order_events (
    event_id      BIGINT PRIMARY KEY,
    order_id      BIGINT NOT NULL REFERENCES orders(order_id),
    event_type    VARCHAR(30) NOT NULL,
    event_at      TIMESTAMP NOT NULL
);

-- 1,000,000 orders
INSERT INTO orders
SELECT
    g,
    (g % 200000) + 1,
    CASE g % 4
        WHEN 0 THEN 'completed'
        WHEN 1 THEN 'pending'
        WHEN 2 THEN 'shipped'
        ELSE 'cancelled'
    END,
    TIMESTAMP '2025-01-01'
        + ((g % 365) * INTERVAL '1 day')
        + ((g % 86400) * INTERVAL '1 second'),
    (100 + (g % 100000) / 100.0)::NUMERIC(12,2)
FROM generate_series(1, 1000000) AS g;

-- 3,000,000 order items: exactly 3 per order
INSERT INTO order_items
SELECT
    g,
    ((g - 1) / 3) + 1,
    (g % 100000) + 1,
    (g % 5) + 1,
    (10 + (g % 5000) / 100.0)::NUMERIC(10,2)
FROM generate_series(1, 3000000) AS g;

-- 2,000,000 events: exactly 2 per order
INSERT INTO order_events
SELECT
    g,
    ((g - 1) / 2) + 1,
    CASE g % 4
        WHEN 0 THEN 'order_created'
        WHEN 1 THEN 'payment_received'
        WHEN 2 THEN 'order_shipped'
        ELSE 'status_updated'
    END,
    TIMESTAMP '2025-01-01'
        + ((g % 365) * INTERVAL '1 day')
        + ((g % 86400) * INTERVAL '1 second')
FROM generate_series(1, 2000000) AS g;

-- Collect baseline statistics before adding workload indexes.
ANALYZE orders;
ANALYZE order_items;
ANALYZE order_events;

-- Source-row counts and initial database footprint.
SELECT 'orders' AS table_name, COUNT(*) AS row_count FROM orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL
SELECT 'order_events', COUNT(*) FROM order_events;

SELECT
    pg_size_pretty(pg_database_size(current_database())) AS database_size;

-- Verify the constrained settings from inside PostgreSQL.
SELECT
    current_setting('work_mem') AS work_mem,
    current_setting('shared_buffers') AS shared_buffers,
    current_setting('effective_cache_size') AS effective_cache_size;
