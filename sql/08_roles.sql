CREATE ROLE sharnilov_operator LOGIN;
CREATE ROLE sharnilov_observer LOGIN;

REVOKE CONNECT ON DATABASE service_center_db FROM PUBLIC;
GRANT CONNECT ON DATABASE service_center_db TO sharnilov_operator, sharnilov_observer;

REVOKE ALL ON SCHEMA service_center FROM PUBLIC;
GRANT USAGE ON SCHEMA service_center TO sharnilov_operator, sharnilov_observer;

GRANT SELECT ON ALL TABLES IN SCHEMA service_center
    TO sharnilov_operator, sharnilov_observer;

GRANT INSERT, UPDATE ON orders, order_services, order_parts
    TO sharnilov_operator;

ALTER DEFAULT PRIVILEGES IN SCHEMA service_center
    GRANT SELECT ON TABLES TO sharnilov_operator, sharnilov_observer;
