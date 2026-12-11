# База данных «Сервисный центр» (станция технического обслуживания)

Учебная практика **УП 11.01 «Разработка, администрирование и защита баз данных»**, ИС 24/9-3.
Проектирование, реализация, наполнение, оптимизация и защита реляционной базы данных средствами SQL.

> Все персональные данные в базе вымышленные. Пароли в материалах проекта отсутствуют.

**Чем этот проект удобен:** комплект `db/` не зависит от конкретной СУБД или инструмента —
одни и те же скрипты работают в VS Code, SQLite Online, DB Browser for SQLite, DBeaver и
терминале `sqlite3`. Полный вариант под PostgreSQL — папка `sql/`.

---

## 1. Описание предметной области

База предназначена для учёта деятельности сервисного центра по обслуживанию и ремонту автомобилей (СТО):

- хранятся сведения о **клиентах** и принадлежащих им **автомобилях** (у клиента может быть несколько автомобилей);
- по каждому автомобилю оформляются **заказы на ремонт** в разные даты; у заказа есть дата приёма, плановая дата завершения (если известна), статус и ответственный сотрудник;
- ведётся **каталог услуг** с наименованием и текущей ценой; один заказ содержит несколько услуг, а одна услуга входит в разные заказы (связь M:N через таблицу позиций) — количество и цена фиксируются на момент оформления заказа;
- учитываются **запчасти** и их **поставщики**; запчасти также включаются в заказы позициями (вторая связь M:N);
- по позициям рассчитывается общая стоимость заказа; статусная модель различает принятые, выполняемые, завершённые и отменённые заказы; у завершённого заказа обязательна фактическая дата завершения.

**Модель:** 9 таблиц в 3НФ, связи 1:N и M:N. Схема, словарь данных и обоснования — в
[`design/data_dictionary.md`](design/data_dictionary.md), ER-диаграмма — [`design/erd.png`](design/erd.png).

## 2. Версия СУБД

| Параметр | Значение |
| --- | --- |
| Целевая СУБД | PostgreSQL 19.0 (установщик EDB на рабочей машине) |
| Среда подготовки и замеров | PostgreSQL 16.2 (скрипты совместимы с PostgreSQL 13+) |
| Минимальная версия | PostgreSQL 13 (используемые средства: `CREATE DATABASE`, `ALTER DATABASE ... SET`, рекурсивные CTE, `EXPLAIN (ANALYZE, BUFFERS)`, роли) |
| Универсальный комплект `db/` | Работает в SQLite Online, VS Code, DB Browser, DBeaver, `sqlite3` (см. раздел 3) |

## 3. Как пользоваться базой (пошагово)

### 3.1. Быстрый старт без установки — SQLite Online (этап проверки преподавателем)

1. Откройте **https://sqliteonline.com**; в левой панели уже выбрана СУБД SQLite.
2. Включите флажок **«Enable foreign keys»** (контроль внешних ключей; в скрипте он
   дополнительно включён командой `PRAGMA foreign_keys = ON;`).
3. Перетащите файл `db/db.sql` в окно браузера (или **File → Open**, или скопируйте текст).
4. Нажмите **Run** — выполнятся все операторы, внизу появится контрольная выборка:
   `clients 20, cars 30, employees 5, services 10, suppliers 6, parts 15, orders 50, order_services 100, order_parts 45`.
5. Запросы Q01–Q10: вставьте `db/queries.sql`, выделяйте один оператор (запрос) —
   от первой строки до точки с запятой — и нажимайте **Ctrl+Enter**.
6. Транзакции D01–D04: так же по блокам из `db/transactions.sql`.
7. **Без SQL совсем**: **File → Open** → `db/service_center.db` — база откроется готовой,
   слева появятся все таблицы с данными.

Подробная инструкция (включая VS Code и другие инструменты) — [`db/ИНСТРУКЦИЯ_ЗАПУСКА.md`](db/ИНСТРУКЦИЯ_ЗАПУСКА.md).

### 3.2. VS Code

1. **File → Open Folder…** → откройте папку `UP_11_01_Шарнилов`.
2. Установите расширения (Ctrl+Shift+X): **SQLite Viewer** (Florian Klampfer) и
   **SQLite3 Editor** (yy0931).
3. Двойной щелчок по `db/service_center.db` — покажет дерево таблиц и данные.
4. Чтобы выполнить всё с нуля: **Terminal → New Terminal** → `cd db`, затем

   ```text
   sqlite3 service_center.db
   sqlite> .read db.sql
   sqlite> .tables
   sqlite> .read queries.sql
   sqlite> .read transactions.sql
   sqlite> .quit
   ```

### 3.3. DB Browser for SQLite / DBeaver

- **DB Browser**: открыть `db/service_center.db` (вкладка «Execute SQL») или
  File → Import → Database from SQL file → `db.sql`.
- **DBeaver**: создать соединение SQLite с путём к `db/service_center.db`, либо выполнить
  текст `db.sql` в SQL-редакторе на новой базе.

### 3.4. Полный вариант под PostgreSQL

Требуются полномочия администратора (например, роль `postgres`). Развёртывание выполняется
только SQL-скриптами, без создания объектов через графический интерфейс.

**Вариант 1 — psql:**

```bash
# 1. Создание базы (выполняется в подключении к служебной базе postgres, вне транзакции)
psql -U postgres -d postgres -f sql/01_create_database.sql

# 2–8. Схема, данные, запросы, транзакции, нагрузка, индексы, роли — в целевой базе
psql -U postgres -d service_center_db -f sql/02_schema.sql
psql -U postgres -d service_center_db -f sql/03_seed.sql
psql -U postgres -d service_center_db -f sql/04_queries.sql
psql -U postgres -d service_center_db -f sql/05_dml_transactions.sql
psql -U postgres -d service_center_db -f sql/06_benchmark_data.sql
psql -U postgres -d service_center_db -f sql/07_indexes.sql
psql -U postgres -d service_center_db -f sql/08_roles.sql
```

**Вариант 2 — DBeaver/pgAdmin:** подключитесь к служебной базе `postgres` и выполните
`01_create_database.sql`; затем подключитесь к созданной базе `service_center_db` и выполните
файлы `02`–`08` по порядку.

Параметр `search_path` целевой базы уже установлен командой `ALTER DATABASE ... SET search_path TO service_center, public` (внутри `01`), поэтому отдельная настройка сессий не требуется. Повторный запуск сценариев выполняется на новой чистой базе (идемпотентность каждого скрипта не требуется по ТЗ); в `02_schema.sql` есть `DROP TABLE IF EXISTS`, позволяющие перезапустить схему в той же базе.

## 4. Состав комплекта

```
UP_11_01_Шарнилов/
├── README.md                 — этот файл
├── db/                        — универсальный комплект (не зависит от инструмента)
│   ├── db.sql                 — единый скрипт: структура + данные + индексы (запускается целиком)
│   ├── queries.sql            — запросы Q01–Q10 (по одному)
│   ├── transactions.sql       — транзакции D01–D04 (по блокам)
│   ├── service_center.db      — готовый файл базы (основной набор + индексы)
│   ├── ИНСТРУКЦИЯ_ЗАПУСКА.md  — пошаговый запуск: SQLite Online, VS Code, другие инструменты
│   └── ПРОТОКОЛ_ПРОВЕРКИ_КОМПЛЕКТА.txt — протокол автопроверки (54 проверки)
├── design/
│   ├── erd.png               — ER-диаграмма
│   └── data_dictionary.md    — словарь данных и обоснования
├── sql/                       — полный вариант под PostgreSQL 19.0
│   ├── 01_create_database.sql   — создание БД (только PostgreSQL, вне транзакции)
│   ├── 02_schema.sql            — схема, 9 таблиц, ключи и ограничения
│   ├── 03_seed.sql              — основной демонстрационный набор
│   ├── 04_queries.sql           — обязательные запросы Q01–Q10
│   ├── 05_dml_transactions.sql  — транзакции D01–D04
│   ├── 06_benchmark_data.sql    — нагрузочный набор (10 000+ заказов)
│   ├── 07_indexes.sql           — дополнительные индексы I01–I03 и обоснованные дополнения
│   └── 08_roles.sql             — роли и права (только PostgreSQL)
├── evidence/
│   ├── plans_before.txt      — планы выполнения до индексов (EXPLAIN ANALYZE, BUFFERS)
│   ├── plans_after.txt       — планы после индексов + сверка результатов
│   ├── acceptance.md         — протокол проверок A01–A13
│   ├── pg_check_report.txt   — полный журнал проверки в PostgreSQL
│   └── sqlite_check_report.txt — полный журнал проверки в SQLite (64 проверки)
└── backup/
    └── database.sql          — резервная копия структуры и данных (pg_dump, plain)
```

Отчёт по учебной практике сдаётся отдельно (DOCX и PDF) и в состав проекта не входит.

## 5. Выполнение запросов и замеров

- **Запросы:** `sql/04_queries.sql` (в комплекте `db/` — `queries.sql`) — каждый запрос Q01–Q10
  оформлен отдельным оператором SQL и выполняется по отдельности (в DBeaver — выделить оператор и выполнить).
- **Транзакции:** `sql/05_dml_transactions.sql` (`db/transactions.sql`) — D01 (атомарное создание
  заказа с позициями, `COMMIT`), D02 (завершение заказа), D03 (удаление тестовой записи с каскадом),
  D04 (изменение с `ROLLBACK`). Изменения выполняются над отдельными тестовыми записями и не
  разрушают основной набор.
- **Замеры планов:** на нагрузочном наборе (после `06`) выполнить `ANALYZE;`, затем для двух
  условий из `evidence/plans_before.txt`:

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) FROM orders
WHERE status IN ('accepted','in_progress')
  AND accepted_at BETWEEN '2025-11-15' AND '2025-12-15';

EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) FROM orders
WHERE status IN ('accepted','in_progress')
  AND planned_completion_date < CURRENT_DATE;
```

сохранить планы до `07_indexes.sql` и повторить те же запросы после него и повторного `ANALYZE;`. Фактические планы среды подготовки — `evidence/plans_before.txt` и `plans_after.txt`.

## 6. Роли и права

| Роль | Действия | Ограничения |
| --- | --- | --- |
| Владелец (учётная запись выполнения скриптов, например `postgres`) | Создание/изменение объектов, управление правами, резервное копирование | Используется для администрирования |
| `sharnilov_operator` (LOGIN) | Подключение, USAGE схемы, SELECT всех таблиц, INSERT и UPDATE `orders`, `order_services`, `order_parts` | Без DELETE, DDL, изменения справочников и управления ролями |
| `sharnilov_observer` (LOGIN) | Подключение, USAGE схемы, SELECT всех таблиц | Без INSERT/UPDATE/DELETE, DDL и управления ролями |

Права PUBLIC закрыты: `REVOKE CONNECT ON DATABASE ... FROM PUBLIC` и `REVOKE ALL ON SCHEMA service_center FROM PUBLIC`; подключения разрешены только перечисленным ролям. Ни оператор, ни наблюдатель не владеют объектами и не имеют `SUPERUSER`/`CREATEDB`/`CREATEROLE` (проверено — `evidence/acceptance.md`, A10–A11).

**Безопасный порядок назначения паролей** (пароли не хранятся в файлах проекта):

1. Выполнить `08_roles.sql` (роли создаются без паролей).
2. В psql под администратором задать пароли интерактивно: `\password sharnilov_operator`, `\password sharnilov_observer` (либо `ALTER ROLE ... PASSWORD`, вводя значение вручную).
3. Проверить подключения отдельными сессиями: `psql -U sharnilov_operator -d service_center_db`.

Примеры разрешённых и запрещённых операций с ожидаемыми сообщениями — в `evidence/pg_check_report.txt`.

## 7. Совместимость комплекта db/ с SQLite

Скрипты `sql/02`–`07` совместимы с SQLite (проверены в SQLite 3.54, 64 проверки — `evidence/sqlite_check_report.txt`). Особенности:

1. `01_create_database.sql` пропускается — в SQLite база создаётся как файл; `08_roles.sql` выполняется только в PostgreSQL (ролей в SQLite нет).
2. В `02_schema.sql` удалить или закомментировать единственную строку `CREATE SCHEMA IF NOT EXISTS service_center;` — в SQLite схемы не поддерживаются. В готовом комплекте `db/db.sql` это уже сделано.
3. Включить контроль внешних ключей: в SQLite Online — опция «Enable foreign keys» (`PRAGMA foreign_keys = ON`), иначе связи не контролируются. PostgreSQL контролирует внешние ключи всегда.
4. Последовательность та же: `02` → `03` → `04` → `05` → `06` → `07` (или один готовый `db/db.sql`).

Совместимость достигнута: типы, понимаемые обеими СУБД; явные значения идентификаторов в наполнении; генерация нагрузочных данных рекурсивным CTE вместо `generate_series`; строковые литералы дат; `LIKE` вместо `ILIKE` и `CASE` вместо `FILTER` (оба варианта допустимы ТЗ; в PostgreSQL возможна замена на ILIKE/FILTER).

## 8. Резервное копирование и восстановление

Копия структуры и данных: `backup/database.sql` (штатный `pg_dump`, plain-формат, роли в дамп не включены).

```bash
# создание копии
pg_dump -U postgres -d service_center_db -f backup/database.sql

# восстановление в отдельную тестовую базу (оригинал не изменяется)
createdb -U postgres service_center_restore_test
psql -U postgres -d service_center_restore_test -f backup/database.sql

# сверка (количество записей, индексы, ограничения) — команды в evidence/acceptance.md, A12
psql -U postgres -d service_center_restore_test -c \
  "SELECT (SELECT COUNT(*) FROM service_center.orders) AS orders, (SELECT COUNT(*) FROM service_center.order_services) AS lines;"
psql -U postgres -d service_center_restore_test -c \
  "SELECT COUNT(*) FROM pg_indexes WHERE schemaname='service_center' AND indexname LIKE 'idx_%';"
DROP DATABASE: после сверки тестовая база удаляется (DROP DATABASE service_center_restore_test;)
```

Факт проверки: восстановление выполнено, сверка записей (20/30/5/10/10 050/20 100/5 045/15/6), 6 дополнительных индексов и 38 ограничений совпали с оригиналом. При восстановлении на другом экземпляре роли разворачиваются отдельно скриптом `08_roles.sql` (в дампе ролей нет).

## 9. Результаты проверок

Все 13 критериев приёмки ТЗ пройдены — таблица с фактическими результатами: [`evidence/acceptance.md`](evidence/acceptance.md). Дополнительно комплект `db/` полностью проверен в SQLite (54/54, протокол — `db/ПРОТОКОЛ_ПРОВЕРКИ_КОМПЛЕКТА.txt`), а полный набор скриптов — 64/64 (`evidence/sqlite_check_report.txt`). Ключевые итоги оптимизации: индекс `idx_orders_accepted_at` ускорил запрос Q01 с 1,21 мс до 0,35 мс (≈ 3,5×), составной `idx_orders_status_planned` — запрос Q08 с 1,40 мс до 0,81 мс (≈ 1,7×); результаты выборок до и после совпадают, последовательное сканирование не отключалось.

## 10. Структура данных (кратко)

| Таблица | Записей (основной/нагрузочный) | Назначение |
| --- | --- | --- |
| `clients` | 20 / 20 | Клиенты (клиент 20 — без заказов, обязательный сценарий) |
| `cars` | 30 / 30 | Автомобили клиентов (у части клиентов по два) |
| `employees` | 5 / 5 | Сотрудники (сотрудник 5 — без заказов) |
| `services` | 10 / 10 | Каталог услуг с разными ценами |
| `orders` | 50 / 10 050 | Заказы: 4 статуса, разные даты и сотрудники, есть просроченные |
| `order_services` | 100 / 20 100 | Позиции услуг (M:N «заказ—услуга») |
| `order_parts` | 45 / 5 045 | Позиции запчастей (M:N «заказ—запчасть») |
| `parts` | 15 / 15 | Запчасти склада |
| `suppliers` | 6 / 6 | Поставщики |

Подробное описание всех полей, типов, ограничений и обоснования решений — [`design/data_dictionary.md`](design/data_dictionary.md).

## 11. Возможные проблемы

| Симптом | Причина и решение |
| --- | --- |
| В SQLite Online после загрузки `.sql` база «пустая» | Файл не загружен в редактор: проверьте, что текст скрипта виден в окне редактора, и нажмите Run. |
| Ошибка `FOREIGN KEY constraint failed` | Контроль внешних ключей включён, а вставка нарушает связь: проверьте, что ссылочная запись существует (или порядок вставки). Это ожидаемое поведение — см. негативные проверки в протоколе. |
| В SQLite Online связи не контролируются | Включите флажок «Enable foreign keys» в левой панели (или выполните `PRAGMA foreign_keys = ON;`). В `db.sql` команда уже стоит первой строкой тела. |
| VS Code не открывает `.db` файл | Установите расширение SQLite Viewer или SQLite3 Editor (Ctrl+Shift+X), затем двойной щелчок по файлу. |
| `sqlite3: command not found` в терминале VS Code | Windows: скачайте sqlite-tools с sqlite.org/download.html и распакуйте `sqlite3.exe` в папку проекта или добавьте в PATH. Linux: `sudo apt install sqlite3`. |
| psql: `FATAL: role "..." is not permitted to log in` | Роли создаются скриптом `08_roles.sql` без паролей; задайте пароль администратором (`\password ...`) и подключайтесь отдельной сессией. |
| psql: `permission denied for schema service_center` | Подключение выполнено ролью, которой не выдано `USAGE ON SCHEMA service_center` (PUBLIC отозван): используйте `sharnilov_operator` / `sharnilov_observer` либо администратора. |
| `ERROR: database "service_center_db" already exists` | База уже создана: повторный запуск `01_create_database.sql` не нужен, продолжайте с `02_schema.sql` (или удалите базу и начните заново). |
| Кириллица в psql отображается знаками вопроса | Запустите psql с клиентской кодировкой UTF-8: `psql ... -c "SET client_encoding TO 'UTF8';"` (обычно настроено по умолчанию). |

## 12. Учебные ограничения

Проект выполнялся по индивидуальному заданию практики УП 11.01: целевая СУБД — PostgreSQL 19.0;
хранимые процедуры и триггеры не предусматривались заданием и не создавались (раздел «Реализация»
отчёта), разграничение доступа выполнено ролями PostgreSQL. Комплект `db/` — это те же данные
и схема в универсальном исполнении для проверки в SQLite Online и работы в VS Code; он не
заменяет полный вариант под PostgreSQL (роли и `CREATE SCHEMA` существуют только в PostgreSQL).
