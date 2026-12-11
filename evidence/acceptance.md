# Протокол проверки приёмки — БД «Сервисный центр» (УП 11.01)

**Проверяемая база:** `service_center_db`, схема `service_center`, 9 таблиц.
**Среда проверки:** PostgreSQL 16.2 (встраиваемый экземпляр среды подготовки; проект ориентирован на PostgreSQL 13+ и целевой установкой PostgreSQL 19.0 — см. README) и SQLite 3.54 (режим проверки «SQLite Online», `PRAGMA foreign_keys = ON`).
**Дата проверок:** 2026-12-08. Все персональные данные вымышленные; пароли ролей в материалах отсутствуют.

---

## 1. Сводная таблица критериев приёмки

| Код | Действие | Ожидаемый результат | Фактический результат | Статус | Подтверждение |
| --- | --- | --- | --- | --- | --- |
| A01 | Сверить ER-диаграмму и словарь данных с фактической схемой | Соответствие: 9 таблиц, все поля, ключи, кратности | ER-диаграмма (`design/erd.png`) и словарь (`design/data_dictionary.md`) полностью совпадают с фактической схемой: 9 таблиц, все поля, PK/FK/UNIQUE/CHECK/DEFAULT и кратности 1:N / M:N сверены автоматически (запрос к `pg_tables` и `sqlite_master`) | PASS | `evidence/pg_check_report.txt`, `evidence/sqlite_check_report.txt` |
| A02 | Развернуть базу с нуля скриптами 01–02 | БД и схема создаются SQL-скриптами, ≥ 6 связанных таблиц | В чистом PostgreSQL: `01` создал БД, `02` создал схему `service_center` и 9 таблиц (9 ≥ 6); связи 1:N (7 шт.) и M:N (2 таблицы позиций) | PASS | `evidence/pg_check_report.txt` (этап 01–02) |
| A03 | Вставить запись с несуществующим обязательным внешним ключом | Отказ | `ERROR: insert or update on table "orders" violates foreign key constraint "orders_car_id_fkey"`; аналогично для `order_services` | PASS | `evidence/pg_check_report.txt`, негативные проверки |
| A04 | Вставить дубликат уникального значения, нарушить CHECK, оставить обязательное поле пустым | Отказы по всем пунктам | `duplicate key value violates unique constraint "clients_phone_key"` / `"cars_vin_key"`; `violates check constraint "orders_status_check"` / `"chk_orders_completed"` / `"chk_orders_dates"` / `"services_price_check"` / `"order_services_quantity_check"` / `"cars_year_of_manufacture_check"`; `violates not-null constraint` — все отклонены; после проверок состав данных не изменился | PASS | `evidence/pg_check_report.txt`, `evidence/sqlite_check_report.txt` |
| A05 | Сверить объёмы основного и нагрузочного наборов | 20 клиентов, 30 устройств, 5 сотрудников, 10 услуг, 50 заказов, 100 позиций; ≥ 10 000 заказов в нагрузке | Факт: 20 / 30 / 5 / 10 / 50 / 100 (+ 45 позиций запчастей, 15 запчастей, 6 поставщиков); нагрузка: 10 050 заказов, 20 100 позиций услуг, 5 045 позиций запчастей; обязательные сценарии присутствуют: клиент 20 без заказов, сотрудник 5 без заказов, просроченные незавершённые (3 359), завершённые, отменённые, клиенты с несколькими заказами | PASS | контрольные SELECT в конце `03_seed.sql` и `06_benchmark_data.sql`, `evidence/sqlite_check_report.txt` |
| A06 | Выполнить Q01–Q10 | Все запросы возвращают содержательные результаты | Все 10 запросов выполняются в PostgreSQL и SQLite. Результаты на основном наборе: Q01 — 7 активных заказов за период; Q02 — 11 совпадений по клиентам и автомобилям; Q03 — заказы с клиентом, автомобилем и сотрудником (JOIN 4 таблиц); Q04 — 20 клиентов, включая клиента 20 с нулём заказов (LEFT JOIN); Q05 — стоимость каждого заказа (услуги + запчасти); Q06 — 2 сотрудника с ≥ 4 завершёнными заказами (HAVING); Q07 — заказы дороже средней стоимости (CTE + подзапрос); Q08 — просроченные незавершённые (сравнение дат с CURRENT_DATE); Q09 — топ-5 услуг (ORDER BY + LIMIT); Q10 — сводка за ноябрь 2026: 8 заказов, из них 3 завершённых, стоимость завершённых посчитана (CASE) | PASS | `evidence/sqlite_check_report.txt`, `evidence/pg_check_report.txt` |
| A07 | Создать заказ и позиции в одной транзакции (D01), затем изменить статус (D02) и удалить тестовый заказ (D03) | Атомарность создания; корректные D02, D03 | D01: `BEGIN` → заказ + 2 позиции услуг + 1 позиция запчасти → `COMMIT`; проверка показала (2, 1) позиции; D02: статус `completed`, `completed_at = CURRENT_DATE`, результат диагностики записан; D03: заказ удалён, позиции удалены каскадно, «осиротевших» записей — 0 | PASS | `evidence/sqlite_check_report.txt`, `evidence/pg_check_report.txt` |
| A08 | Выполнить изменение с откатом (D04) | ROLLBACK отменяет изменение | UPDATE цены услуги № 2 внутри транзакции показал +500; после `ROLLBACK` цена исходная — 2500.00 | PASS | `evidence/sqlite_check_report.txt`, `evidence/pg_check_report.txt` |
| A09 | Создать три+ дополнительных индекса, сохранить планы до/после | Индексы обоснованы, два сравнения планов сохранены, результаты совпадают | Создано 6 индексов: `idx_order_services_order_id` (I01), `idx_order_parts_order_id` (I01-доп), `idx_orders_accepted_at` (I02), `idx_orders_status_accepted` (I03, составной), `idx_orders_status_planned` (доп, для Q08), `idx_clients_last_name` (доп, для Q02). Планы: B1 (условия Q01) — Seq Scan 1,213 мс → Bitmap Index Scan 0,351 мс (в 3,5 раза быстрее, буферы 171 → 173); B2 (условия Q08) — Seq Scan 1,403 мс → Bitmap Heap Scan по `idx_orders_status_planned` 0,811 мс (в 1,7 раза). Результаты до/после совпадают: B1 = 285, B2 = 3359 | PASS | `evidence/plans_before.txt`, `evidence/plans_after.txt` |
| A10 | Проверить роль оператора отдельными подключениями | Чтение и INSERT/UPDATE заказов и позиций разрешены; DELETE, DDL, изменение справочников запрещены | Разрешено: SELECT всех таблиц, INSERT в `orders` и `order_services`, UPDATE `orders`. Запрещено (реальные сообщения): `permission denied for table orders` (DELETE), `permission denied for table services` (UPDATE и INSERT справочника), `permission denied for schema service_center` (CREATE TABLE), `must be owner of table order_parts` (DROP). Флаги rolsuper/rolcreatedb/rolcreaterole = false | PASS | `evidence/pg_check_report.txt` |
| A11 | Проверить роль наблюдателя отдельными подключениями | Только чтение | Разрешено: SELECT всех таблиц. Запрещено: INSERT/UPDATE/DELETE — `permission denied for table orders`; CREATE TABLE — `permission denied for schema service_center` | PASS | `evidence/pg_check_report.txt` |
| A12 | Восстановить резервную копию в отдельную тестовую базу | Копия восстанавливается, состав сверяется | `pg_dump` → `backup/database.sql` (1,75 МБ); восстановление в `service_center_restore_test` выполнено; сверка: 20 / 30 / 5 / 10 / 10 050 / 20 100 / 5 045 / 15 / 6 записей — совпадает с оригиналом; индексы idx_* — 6; ограничений (PK/FK/UNIQUE/CHECK) — 38; оригинал не изменялся | PASS | `evidence/pg_check_report.txt` (этап резервного копирования) |
| A13 | Проверить воспроизводимость комплекта и отсутствие секретов | Комплект разворачивается с нуля, отчёт соответствует работе, секретов нет | Полный прогон «с нуля» выполнен дважды (PostgreSQL и SQLite) без ручных действий; порядок файлов задокументирован в README; пароли ролей задаются локально (`\password`) и в файлах отсутствуют; отчёт по практике оформлен по методичке института | PASS | README.md, `sql/` |

## 2. Проверки в SQLite Online (дополнительно к PostgreSQL)

Полный протокол — `evidence/sqlite_check_report.txt`: **64 проверки, все пройдены**.
- развёртывание `02_schema.sql` (в SQLite без строки `CREATE SCHEMA`), наполнение, все Q01–Q10, D01–D04, нагрузочный набор, индексы;
- 12 негативных проверок ограничений (FK, UNIQUE, CHECK, NOT NULL) — все отклонены с `IntegrityError`;
- контроль внешних ключей: `PRAGMA foreign_keys = ON` (в SQLite Online — включить «Enable foreign keys»).

## 3. Реальные сообщения PostgreSQL при ожидаемых отказах

Зафиксированы в `evidence/pg_check_report.txt` (негативные проверки и проверка прав):
- нарушение внешнего ключа: `ERROR: insert or update on table "orders" violates foreign key constraint "orders_car_id_fkey"`;
- дубликат уникального значения: `ERROR: duplicate key value violates unique constraint "clients_phone_key"`;
- нарушение CHECK статуса: `ERROR: new row for relation "orders" violates check constraint "orders_status_check"`;
- нарушение CHECK завершённого заказа: `ERROR: new row for relation "orders" violates check constraint "chk_orders_completed"`;
- нарушение CHECK дат: `ERROR: ... violates check constraint "chk_orders_dates"`;
- нарушение NOT NULL: `ERROR: null value in column "problem_description" of relation "orders" violates not-null constraint`;
- отказ в правах: `ERROR: permission denied for table orders`, `ERROR: permission denied for schema service_center`, `ERROR: must be owner of table order_parts`;
- изоляция PUBLIC: `FATAL: permission denied for database "service_center_db"` для роли без явных прав.

## 4. Сравнение планов выполнения (кратко)

| Замер | Условие | До индексов | После индексов | Результат |
| --- | --- | --- | --- | --- |
| B1 (Q01) | активные заказы за период 2025-11-15…2025-12-15 | Seq Scan, 1,213 мс, 171 буфер | Bitmap Index Scan по `idx_orders_accepted_at`, 0,351 мс | ускорение ≈ 3,5×, результаты совпадают (285 строк) |
| B2 (Q08) | незавершённые заказы с просроченной плановой датой | Seq Scan, 1,403 мс, 171 буфер | Bitmap Heap Scan по `idx_orders_status_planned`, 0,811 мс | ускорение ≈ 1,7×, результаты совпадают (3 359 строк) |

Вывод: оба индекса применены планировщиком без отключения последовательного сканирования и без изменения его настроек; выбор селективных условий (период ≈ 2,8 % строк) даёт практический выигрыш; на менее селективных условиях планировщик вправе выбрать Seq Scan — это нормальное поведение и будет объяснено в отчёте.
