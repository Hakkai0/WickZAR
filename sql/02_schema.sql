CREATE SCHEMA IF NOT EXISTS service_center;

DROP TABLE IF EXISTS order_parts;
DROP TABLE IF EXISTS order_services;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS parts;
DROP TABLE IF EXISTS suppliers;
DROP TABLE IF EXISTS services;
DROP TABLE IF EXISTS cars;
DROP TABLE IF EXISTS employees;
DROP TABLE IF EXISTS clients;

CREATE TABLE clients (
    client_id      INTEGER PRIMARY KEY,
    last_name      VARCHAR(50)   NOT NULL,
    first_name     VARCHAR(50)   NOT NULL,
    patronymic     VARCHAR(50),
    phone          VARCHAR(20)   NOT NULL UNIQUE,
    email          VARCHAR(100),
    address        VARCHAR(255),
    registered_at  TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE cars (
    car_id               INTEGER PRIMARY KEY,
    client_id            INTEGER      NOT NULL
        REFERENCES clients(client_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    brand                VARCHAR(50)  NOT NULL,
    model                VARCHAR(50)  NOT NULL,
    vin                  VARCHAR(17)  NOT NULL UNIQUE,
    year_of_manufacture  SMALLINT     NOT NULL
        CHECK (year_of_manufacture BETWEEN 1950 AND 2100),
    color                VARCHAR(30),
    mileage_km           INTEGER      NOT NULL DEFAULT 0
        CHECK (mileage_km >= 0)
);

CREATE TABLE employees (
    employee_id    INTEGER PRIMARY KEY,
    last_name      VARCHAR(50)   NOT NULL,
    first_name     VARCHAR(50)   NOT NULL,
    patronymic     VARCHAR(50),
    position_name  VARCHAR(100)  NOT NULL,
    phone          VARCHAR(20),
    hire_date      DATE          NOT NULL,
    is_active      SMALLINT      NOT NULL DEFAULT 1
        CHECK (is_active IN (0, 1))
);

CREATE TABLE services (
    service_id        INTEGER PRIMARY KEY,
    service_name      VARCHAR(150)  NOT NULL UNIQUE,
    description       VARCHAR(500),
    duration_minutes  INTEGER       NOT NULL
        CHECK (duration_minutes > 0),
    price             NUMERIC(10,2) NOT NULL
        CHECK (price >= 0)
);

CREATE TABLE suppliers (
    supplier_id    INTEGER PRIMARY KEY,
    supplier_name  VARCHAR(150)  NOT NULL UNIQUE,
    phone          VARCHAR(20),
    email          VARCHAR(100),
    address        VARCHAR(255)
);

CREATE TABLE parts (
    part_id          INTEGER PRIMARY KEY,
    part_name        VARCHAR(150)  NOT NULL,
    article_number   VARCHAR(50)   UNIQUE,
    purchase_price   NUMERIC(10,2) NOT NULL
        CHECK (purchase_price >= 0),
    sale_price       NUMERIC(10,2) NOT NULL
        CHECK (sale_price >= 0),
    stock_quantity   INTEGER       NOT NULL DEFAULT 0
        CHECK (stock_quantity >= 0),
    supplier_id      INTEGER
        REFERENCES suppliers(supplier_id)
        ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE TABLE orders (
    order_id                 INTEGER PRIMARY KEY,
    car_id                   INTEGER       NOT NULL
        REFERENCES cars(car_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    client_id                INTEGER       NOT NULL
        REFERENCES clients(client_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    employee_id              INTEGER       NOT NULL
        REFERENCES employees(employee_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    accepted_at              DATE          NOT NULL,
    planned_completion_date  DATE,
    completed_at             DATE,
    problem_description      VARCHAR(1000) NOT NULL,
    diagnostic_result        VARCHAR(1000),
    status                   VARCHAR(20)   NOT NULL DEFAULT 'accepted'
        CHECK (status IN ('accepted', 'in_progress', 'completed', 'cancelled')),
    CONSTRAINT chk_orders_dates CHECK (
        (planned_completion_date IS NULL OR planned_completion_date >= accepted_at)
        AND
        (completed_at IS NULL OR completed_at >= accepted_at)
    ),
    CONSTRAINT chk_orders_completed CHECK (
        status <> 'completed' OR completed_at IS NOT NULL
    )
);

CREATE TABLE order_services (
    order_service_id  INTEGER PRIMARY KEY,
    order_id          INTEGER       NOT NULL
        REFERENCES orders(order_id) ON DELETE CASCADE ON UPDATE CASCADE,
    service_id        INTEGER       NOT NULL
        REFERENCES services(service_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    quantity          INTEGER       NOT NULL DEFAULT 1
        CHECK (quantity > 0),
    price_at_order    NUMERIC(10,2) NOT NULL
        CHECK (price_at_order >= 0)
);

CREATE TABLE order_parts (
    order_part_id   INTEGER PRIMARY KEY,
    order_id        INTEGER       NOT NULL
        REFERENCES orders(order_id) ON DELETE CASCADE ON UPDATE CASCADE,
    part_id         INTEGER       NOT NULL
        REFERENCES parts(part_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    quantity        INTEGER       NOT NULL DEFAULT 1
        CHECK (quantity > 0),
    price_at_order  NUMERIC(10,2) NOT NULL
        CHECK (price_at_order >= 0)
);
