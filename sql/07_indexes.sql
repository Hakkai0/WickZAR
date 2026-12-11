CREATE INDEX idx_order_services_order_id ON order_services (order_id);

CREATE INDEX idx_order_parts_order_id ON order_parts (order_id);

CREATE INDEX idx_orders_accepted_at ON orders (accepted_at);

CREATE INDEX idx_orders_status_accepted ON orders (status, accepted_at);

CREATE INDEX idx_orders_status_planned ON orders (status, planned_completion_date);

CREATE INDEX idx_clients_last_name ON clients (last_name);

ANALYZE;
