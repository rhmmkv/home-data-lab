# SQL анализа REES46 Electronics

Запросы для PostgreSQL, схема `rees46`, одна таблица `events` — одна строка на событие. Аналитические запросы читают исходную таблицу; промежуточные таблицы не создаются, все шаги — CTE. Исключение — витрина `mart` версии 0.5: дневные цифры по записанным правилам ([требования](../../docs/mart.md)), из которых строится прогноз.

| Файл | Назначение |
|---|---|
| [01_create_tables.sql](01_create_tables.sql) | Схема `rees46`, таблица `events`, права чтения для `analyst` |
| [02_verify_import.sql](02_verify_import.sql) | Сверка 11 показателей с исходным CSV: строки, типы событий, пользователи, выручка, границы времени, пропуски |
| [03_session_funnel.sql](03_session_funnel.sql) | Воронка по сессиям для двух определений сессии (вопрос 1) |
| [04_retention_cohorts.sql](04_retention_cohorts.sql) | Недельные когорты и retention (вопрос 2) |
| [05_rfm_segments.sql](05_rfm_segments.sql) | RFM-баллы и сегменты покупателей (вопрос 3) |
| [06_mart.sql](06_mart.sql) | Витрина `mart` (версия 0.5): `daily_category` — день × категория, `daily_users` — DAU по дням |
| [07_verify_mart.sql](07_verify_mart.sql) | Сверка витрины с 13 ожидаемыми значениями; запускать после создания и после каждого `REFRESH` |

Загрузка CSV — [scripts/import_rees46.sh](../../scripts/import_rees46.sh): создаёт таблицу (SQL 01), выполняет `COPY` и сверку (SQL 02).

Используемые приёмы: оконные функции `LAG`, нарастающая `sum() over`, `max() over`, `percentile_disc`, `bool_or`, `date_trunc`, `cross join` со строкой границ. В витрине: `row_number()` для повторов, `generate_series` и `cross join` для полной сетки дней и категорий, `left join` с `coalesce`, материализованные представления и уникальные индексы.

[Отчёт v0.3](../../analysis/rees46/REPORT.md) · [Отчёт v0.5: прогноз](../../analysis/forecast/REPORT.md) · [Порядок воспроизведения](../../docs/reproduce.md#7-повторить-анализ-rees46-версия-03)
