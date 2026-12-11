BEGIN;

INSERT INTO orders (order_id, car_id, client_id, employee_id, accepted_at,
                    planned_completion_date, completed_at, status,
                    problem_description, diagnostic_result)
SELECT COALESCE(MAX(order_id), 0) + 1,
       5,
       5,
       1,
       '2026-11-20',
       '2026-11-25',
       NULL,
       'accepted',
       'ТЕСТ D01: проверка атомарного создания заказа',
       NULL
FROM orders;

INSERT INTO order_services (order_service_id, order_id, service_id, quantity,
                            price_at_order)
SELECT COALESCE(MAX(order_service_id), 0) + 1,
       (SELECT MAX(order_id) FROM orders),
       1, 1, 1200.00
FROM order_services;

INSERT INTO order_services (order_service_id, order_id, service_id, quantity,
                            price_at_order)
SELECT COALESCE(MAX(order_service_id), 0) + 1,
       (SELECT MAX(order_id) FROM orders),
       3, 2, 3200.00
FROM order_services;

INSERT INTO order_parts (order_part_id, order_id, part_id, quantity, price_at_order)
SELECT COALESCE(MAX(order_part_id), 0) + 1,
       (SELECT MAX(order_id) FROM orders),
       2, 1, 1200.00
FROM order_parts;

COMMIT;

SELECT o.order_id                    AS "№ заказа",
       o.status                      AS "Статус",
       o.problem_description         AS "Описание"
FROM orders o
WHERE o.problem_description LIKE 'ТЕСТ D01%';

SELECT (SELECT COUNT(*) FROM order_services
        WHERE order_id = t.order_id) AS "Позиций услуг",
       (SELECT COUNT(*) FROM order_parts
        WHERE order_id = t.order_id) AS "Позиций запчастей"
FROM orders t
WHERE t.problem_description LIKE 'ТЕСТ D01%';

SELECT os.order_service_id           AS "№ позиции",
       os.service_id                 AS "Услуга",
       os.quantity                   AS "Кол-во",
       os.price_at_order             AS "Цена"
FROM order_services os
WHERE os.order_id = (SELECT order_id FROM orders
                     WHERE problem_description LIKE 'ТЕСТ D01%');

UPDATE orders
SET status = 'completed',
    completed_at = CURRENT_DATE,
    diagnostic_result = 'Выполнено в рамках проверки D02'
WHERE problem_description LIKE 'ТЕСТ D01%';

SELECT o.order_id               AS "№ заказа",
       o.status                 AS "Статус",
       o.accepted_at            AS "Принят",
       o.completed_at           AS "Завершён",
       o.diagnostic_result      AS "Результат"
FROM orders o
WHERE o.problem_description LIKE 'ТЕСТ D01%';

BEGIN;

DELETE FROM orders
WHERE problem_description LIKE 'ТЕСТ D01%';

COMMIT;

SELECT COUNT(*) AS "Осталось тестовых заказов"
FROM orders WHERE problem_description LIKE 'ТЕСТ D01%';

SELECT COUNT(*) AS "Осталось позиций без заказа"
FROM order_services
WHERE order_id NOT IN (SELECT order_id FROM orders);

SELECT COUNT(*) AS "Осталось запчастей без заказа"
FROM order_parts
WHERE order_id NOT IN (SELECT order_id FROM orders);

BEGIN;

UPDATE services
SET price = price + 500
WHERE service_id = 2;

SELECT service_id, service_name, price AS "Цена в транзакции"
FROM services WHERE service_id = 2;

ROLLBACK;

SELECT service_id, service_name, price AS "Цена после ROLLBACK"
FROM services WHERE service_id = 2;
