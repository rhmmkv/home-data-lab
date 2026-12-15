-- Home Data Lab v0.5.0: витрина продаж REES46, схема mart.
-- Запускать в home_data_lab ролью lab_admin, psql с ON_ERROR_STOP=1, после загрузки
-- rees46.events (scripts/import_rees46.sh). Проверка — 07_verify_mart.sql.
-- Требования и правила — docs/mart.md.
--
-- Две материализованные витрины:
--   mart.daily_category — одна строка = день × категория верхнего уровня:
--                         выручка, покупки, просмотры; полная сетка дней и категорий.
--   mart.daily_users    — одна строка = день: DAU. DAU хранится отдельно, потому что
--                         один человек бывает в нескольких категориях за день.
-- Правила: полностью одинаковые строки считаются одним событием (row_number, rn = 1);
-- событие без category_code идёт в категорию unknown; день — по UTC; день без событий
-- в категории — строка с нулями. Обновление: REFRESH MATERIALIZED VIEW, полный пересчёт.

BEGIN;

CREATE SCHEMA mart AUTHORIZATION lab_admin;

CREATE MATERIALIZED VIEW mart.daily_category AS (
-- cte1: одна строка из каждой группы полностью одинаковых событий; пустое название категории -> unknown
with cte1 as (
	select *,
		coalesce(category_code, 'unknown') as full_category_code
	from (
		select *, row_number() over (partition by event_time, product_id, event_type, category_id, category_code, brand, price, user_id, user_session) as rn
		from rees46.events e 
	) t
	where rn = 1
),
	-- cte2: категория верхнего уровня — часть category_code до первой точки
	cte2 as (
	select *,
		split_part(full_category_code, '.', 1) as first_level
	from cte1
),
	-- days: календарь от первого до последнего дня данных, без пропусков
	days as (
		select generate_series(
			min(event_time::date),
			max(event_time::date),
			'1 day')::date as event_time
		from cte1
),
	first_level_cat as (
		select distinct first_level
		from cte2
),
	-- net: полная сетка «каждый день × каждая категория»
	net as (
	select *
	from days
	cross join first_level_cat 
),
	-- facts: фактические суммы по дню и категории
	facts as (
		select
			event_time::date,
			first_level,
			sum(price) filter (where event_type = 'purchase') amount,
			count(*) filter (where event_type = 'purchase') cnt_purchase,
			count(*) filter (where event_type = 'view') cnt_view
		from cte2
		group by
			event_time::date,
			first_level
),
	-- showcase1: сетка + факты; пары без событий получают нули
	showcase1 as (
		select 
			net.event_time as day,
			net.first_level as category,
			coalesce(facts.amount, 0) as revenue,
			coalesce(facts.cnt_purchase, 0) as purchases,
			coalesce(facts.cnt_view, 0) as views
		from net
		left join facts on net.event_time = facts.event_time and net.first_level = facts.first_level
)
SELECT *
FROM showcase1
);

CREATE MATERIALIZED VIEW mart.daily_users AS (
-- cte1: одна строка из каждой группы полностью одинаковых событий; пустое название категории -> unknown
with cte1 as (
	select *,
		coalesce(category_code, 'unknown') as full_category_code
	from (
		select *, row_number() over (partition by event_time, product_id, event_type, category_id, category_code, brand, price, user_id, user_session) as rn
		from rees46.events e 
	) t
	where rn = 1
),
	-- days: календарь от первого до последнего дня данных, без пропусков
	days as (
		select generate_series(
			min(event_time::date),
			max(event_time::date),
			'1 day')::date as event_time
		from cte1
),
	-- showcase2: DAU по календарю; LEFT JOIN оставляет дни без событий с нулём
	showcase2 as (
		select days.event_time as day, count(distinct user_id) as dau
		from days
		left join cte1 on cte1.event_time::date = days.event_time
		group by days.event_time
)
SELECT *
FROM showcase2
);

-- Уникальные индексы: база сама не допустит повторов ключа (и они нужны для REFRESH ... CONCURRENTLY).
CREATE UNIQUE INDEX daily_category_idx
    ON mart.daily_category (day, category);

CREATE UNIQUE INDEX daily_users_idx
    ON mart.daily_users(day);


-- analyst только читает витрину.
GRANT USAGE ON SCHEMA mart TO analyst;
GRANT SELECT ON ALL TABLES IN SCHEMA mart TO analyst;

COMMIT;
