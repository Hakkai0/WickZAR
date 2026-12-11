SELECT o.order_id                       AS "№ заказа",
       o.accepted_at                    AS "Дата приёма",
       o.status                         AS "Статус",
       c.last_name || ' ' || c.first_name AS "Клиент",
       cr.brand || ' ' || cr.model      AS "Автомобиль"
FROM orders o
JOIN clients c ON c.client_id = o.client_id
JOIN cars    cr ON cr.car_id = o.car_id
WHERE o.status IN ('accepted', 'in_progress')
  AND o.accepted_at BETWEEN '2025-11-15' AND '2025-12-15'
ORDER BY o.accepted_at;

SELECT 'Клиент'      AS "Тип",
       cl.last_name || ' ' || cl.first_name AS "Найдено",
       cl.phone      AS "Контакт"
FROM clients cl
WHERE cl.last_name LIKE '%ов'
UNION ALL
SELECT 'Автомобиль'  AS "Тип",
       cr.brand || ' ' || cr.model AS "Найдено",
       cr.vin        AS "Контакт"
FROM cars cr
WHERE cr.brand LIKE 'T%';

SELECT o.order_id                    AS "№ заказа",
       o.accepted_at                 AS "Дата приёма",
       o.status                      AS "Статус",
       cl.last_name || ' ' || cl.first_name AS "Клиент",
       cl.phone                      AS "Телефон клиента",
       cr.brand || ' ' || cr.model   AS "Автомобиль",
       e.last_name || ' ' || e.first_name AS "Ответственный"
FROM orders o
JOIN clients   cl ON cl.client_id = o.client_id
JOIN cars      cr ON cr.car_id = o.car_id
JOIN employees e  ON e.employee_id = o.employee_id
ORDER BY o.order_id
LIMIT 15;

SELECT cl.client_id                     AS "№",
       cl.last_name || ' ' || cl.first_name AS "Клиент",
       COUNT(o.order_id)                AS "Кол-во заказов"
FROM clients cl
LEFT JOIN orders o ON o.client_id = cl.client_id
GROUP BY cl.client_id, cl.last_name, cl.first_name
ORDER BY cl.client_id;

SELECT o.order_id                                        AS "№ заказа",
       o.status                                          AS "Статус",
       COALESCE(s.services_cost, 0)                      AS "Услуги",
       COALESCE(p.parts_cost, 0)                         AS "Запчасти",
       COALESCE(s.services_cost, 0) + COALESCE(p.parts_cost, 0) AS "Итого"
FROM orders o
LEFT JOIN (
    SELECT order_id, SUM(quantity * price_at_order) AS services_cost
    FROM order_services
    GROUP BY order_id
) s ON s.order_id = o.order_id
LEFT JOIN (
    SELECT order_id, SUM(quantity * price_at_order) AS parts_cost
    FROM order_parts
    GROUP BY order_id
) p ON p.order_id = o.order_id
ORDER BY o.order_id
LIMIT 15;

SELECT e.employee_id                     AS "№",
       e.last_name || ' ' || e.first_name AS "Сотрудник",
       COUNT(*)                          AS "Завершённых заказов"
FROM orders o
JOIN employees e ON e.employee_id = o.employee_id
WHERE o.status = 'completed'
GROUP BY e.employee_id, e.last_name, e.first_name
HAVING COUNT(*) >= 4
ORDER BY COUNT(*) DESC;

WITH order_costs AS (
    SELECT o.order_id AS order_id,
           COALESCE(s.services_cost, 0) + COALESCE(p.parts_cost, 0) AS order_cost
    FROM orders o
    LEFT JOIN (
        SELECT order_id, SUM(quantity * price_at_order) AS services_cost
        FROM order_services GROUP BY order_id
    ) s ON s.order_id = o.order_id
    LEFT JOIN (
        SELECT order_id, SUM(quantity * price_at_order) AS parts_cost
        FROM order_parts GROUP BY order_id
    ) p ON p.order_id = o.order_id
)
SELECT oc.order_id                     AS "№ заказа",
       oc.order_cost                   AS "Стоимость"
FROM order_costs oc
WHERE oc.order_cost > (SELECT AVG(order_cost) FROM order_costs WHERE order_cost > 0)
ORDER BY oc.order_cost DESC;

SELECT o.order_id                      AS "№ заказа",
       o.accepted_at                   AS "Дата приёма",
       o.planned_completion_date       AS "Плановая дата",
       o.status                        AS "Статус",
       cl.last_name || ' ' || cl.first_name AS "Клиент"
FROM orders o
JOIN clients cl ON cl.client_id = o.client_id
WHERE o.status IN ('accepted', 'in_progress')
  AND o.planned_completion_date < CURRENT_DATE
ORDER BY o.planned_completion_date
LIMIT 15;

SELECT s.service_id                     AS "№",
       s.service_name                   AS "Услуга",
       COUNT(os.order_service_id)       AS "Применений",
       SUM(os.quantity)                 AS "Суммарное количество",
       SUM(os.quantity * os.price_at_order) AS "Выручка"
FROM services s
JOIN order_services os ON os.service_id = s.service_id
GROUP BY s.service_id, s.service_name
ORDER BY COUNT(os.order_service_id) DESC, SUM(os.quantity * os.price_at_order) DESC
LIMIT 5;

SELECT
    COUNT(*)                                                     AS "Всего",
    SUM(CASE WHEN o.status = 'accepted'    THEN 1 ELSE 0 END)    AS "Принято",
    SUM(CASE WHEN o.status = 'in_progress' THEN 1 ELSE 0 END)    AS "В работе",
    SUM(CASE WHEN o.status = 'completed'   THEN 1 ELSE 0 END)    AS "Завершено",
    SUM(CASE WHEN o.status = 'cancelled'   THEN 1 ELSE 0 END)    AS "Отменено",
    COALESCE(SUM(CASE WHEN o.status = 'completed'
                      THEN oc.order_cost END), 0)                AS "Стоимость завершённых"
FROM orders o
LEFT JOIN (
    SELECT os.order_id AS order_id,
           SUM(os.quantity * os.price_at_order) AS order_cost
    FROM order_services os
    GROUP BY os.order_id
) oc ON oc.order_id = o.order_id
WHERE o.accepted_at >= '2026-11-01'
  AND o.accepted_at <  '2026-12-01';
