-- Home Data Lab v0.5.0: проверка витрины mart, только чтение.
-- Запускать в home_data_lab ролью lab_admin или analyst, psql с ON_ERROR_STOP=1,
-- после 06_mart.sql и после каждого REFRESH MATERIALIZED VIEW.
-- Ожидаемые значения посчитаны по rees46.events до сборки витрины: полностью
-- одинаковые строки — один раз, день по UTC (docs/mart.md). Во всех строках
-- matches должно быть t.

WITH checks (check_name, actual, expected) AS (
    -- daily_category: одна строка на день и категорию верхнего уровня
    SELECT 'daily_category rows', count(*)::text, '2370'
    FROM mart.daily_category
    UNION ALL
    SELECT 'daily_category distinct day+category',
           count(DISTINCT (day, category))::text, '2370'
    FROM mart.daily_category
    UNION ALL
    SELECT 'daily_category empty keys',
           count(*) FILTER (WHERE day IS NULL OR category IS NULL)::text, '0'
    FROM mart.daily_category
    UNION ALL
    SELECT 'categories incl. unknown', count(DISTINCT category)::text, '15'
    FROM mart.daily_category
    UNION ALL
    SELECT 'revenue', sum(revenue)::text, '5125113.92'
    FROM mart.daily_category
    UNION ALL
    SELECT 'purchases', sum(purchases)::text, '37343'
    FROM mart.daily_category
    UNION ALL
    SELECT 'views', sum(views)::text, '793099'
    FROM mart.daily_category
    UNION ALL
    SELECT 'first day', min(day)::text, '2020-09-24'
    FROM mart.daily_category
    UNION ALL
    SELECT 'last day', max(day)::text, '2021-02-28'
    FROM mart.daily_category
    UNION ALL
    -- daily_users: одна строка на день
    SELECT 'daily_users rows', count(*)::text, '158'
    FROM mart.daily_users
    UNION ALL
    SELECT 'daily_users distinct days', count(DISTINCT day)::text, '158'
    FROM mart.daily_users
    UNION ALL
    SELECT 'daily_users empty days', count(*) FILTER (WHERE day IS NULL)::text, '0'
    FROM mart.daily_users
    UNION ALL
    -- Сумма DAU — это «человеко-дни», а не люди: уникальных пользователей 407 283.
    SELECT 'sum of dau', sum(dau)::text, '467039'
    FROM mart.daily_users
)
SELECT check_name, actual, expected, actual = expected AS matches
FROM checks;
