/* Проект по внутриигровой валюте
 * Цель проекта: изучить влияние характеристик игроков и их игровых персонажей 
 * на покупку внутриигровой валюты, а также оценить 
 * активность игроков при совершении внутриигровых покупок
 * 
 * Автор: Некрасова Дарья Михайловна
 * Дата: 08.09.2025
*/

-- Часть 1. Исследовательский анализ данных
-- Задача 1. Исследование доли платящих игроков

-- 1.1. Доля платящих пользователей по всем данным:
SELECT COUNT(id) AS all_players,
		SUM(payer) AS pay_players,
		ROUND(AVG(payer)::NUMERIC, 3) AS dolya
FROM fantasy.users;

-- 1.2. Доля платящих пользователей в разрезе расы персонажа:
SELECT r.race, 
	SUM(u.payer) AS pay_race,
	COUNT(u.race_id) AS all_race,
	ROUND(AVG(u.payer)::NUMERIC, 3) AS dolya_pay_race
FROM fantasy.users AS u
JOIN fantasy.race AS r ON u.race_id = r.race_id
GROUP BY r.race
ORDER BY pay_race DESC;

-- Задача 2. Исследование внутриигровых покупок
-- 2.1. Статистические показатели по полю amount:
SELECT COUNT(amount) AS all_pokup,
		SUM(amount) AS stoim_all_pokup,
		MIN(amount) AS min_pokup,
		MAX(amount) AS max_pokup,
		ROUND(AVG(amount)::NUMERIC, 3) AS avg_pokup,
		ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY amount)::NUMERIC, 3) AS mediana_pokup,
		ROUND(STDDEV(amount)::NUMERIC, 3) AS stand_otkl_pokup
FROM fantasy.events;
--Без нулевых покупок
SELECT COUNT(amount) AS all_pokup,
		SUM(amount) AS stoim_all_pokup,
		MIN(amount) AS min_pokup,
		MAX(amount) AS max_pokup,
		ROUND(AVG(amount)::NUMERIC, 3) AS avg_pokup,
		ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY amount)::NUMERIC, 3) AS mediana_pokup,
		ROUND(STDDEV(amount)::NUMERIC, 3) AS stand_otkl_pokup
FROM fantasy.events
WHERE amount <> 0;

-- 2.2: Аномальные нулевые покупки:
SELECT COUNT(transaction_id) FILTER (WHERE amount = 0) AS kol_null_pokup,
		ROUND(COUNT(transaction_id) FILTER (WHERE amount = 0) / COUNT(transaction_id)::NUMERIC, 5) AS dolya_naull_pokup
FROM fantasy.events;
--Проверка приобретений за 0 денег
SELECT DISTINCT game_items
FROM fantasy.items
WHERE item_code IN (SELECT item_code 
					FROM fantasy.events
					WHERE amount = 0);
	
-- 2.3: Популярные эпические предметы:
SELECT i.game_items,
		COUNT(e.transaction_id) AS abs_kolvo,
		ROUND(COUNT(e.transaction_id) / (SELECT COUNT(transaction_id) FROM fantasy.events)::NUMERIC, 6) AS otn_kolvo,
		ROUND(COUNT(DISTINCT e.id) / (SELECT COUNT(DISTINCT id) FROM fantasy.events)::NUMERIC, 5) AS dolya_igr
FROM fantasy.events AS e 
JOIN fantasy.items AS i USING(item_code)
WHERE e.amount <> 0
GROUP BY i.game_items
ORDER BY abs_kolvo DESC;
-- Предметы, которые ни разу не покупали
SELECT game_items
FROM fantasy.items 
WHERE item_code NOT IN (SELECT DISTINCT item_code
						FROM fantasy.events);

-- Часть 2. Решение ad hoc-задачи
-- Задача: Зависимость активности игроков от расы персонажа:
WITH tabl1 AS (
	SELECT r.race,
		COUNT(u.id) all_players_race
	FROM fantasy.users AS u 
	JOIN fantasy.race AS r USING(race_id)
	GROUP BY r.race),
tabl2 AS (
	SELECT r.race,
		COUNT(DISTINCT e.id) AS soversh_pokup,
		ROUND(COUNT(DISTINCT e.id) FILTER (WHERE u.payer = 1)  / COUNT(DISTINCT e.id)::NUMERIC, 4) AS dolya_pay_race
	FROM fantasy.users AS u 
	JOIN fantasy.race AS r USING(race_id)
	LEFT JOIN fantasy.events AS e USING(id)
	WHERE e.amount <> 0
	GROUP BY r.race),
tabl3 AS (
	SELECT r.race,
		COUNT(e.transaction_id) AS kolvo_pokup_one,
		AVG(e.amount) AS sred_stoim,
		SUM(e.amount) AS summa_pokup
	FROM fantasy.users AS u 
	JOIN fantasy.race AS r USING(race_id)
	LEFT JOIN fantasy.events AS e USING(id)
	WHERE e.amount <> 0
	GROUP BY r.race)
SELECT t1.race, 
	t1.all_players_race,
	t2.soversh_pokup,
	ROUND(t2.soversh_pokup / t1.all_players_race::NUMERIC, 4) AS dolya_soversh_pokup,
	t2.dolya_pay_race,
	ROUND(t3.kolvo_pokup_one / t2.soversh_pokup::NUMERIC, 4) AS sred_kolvo_one,
	ROUND((AVG(t3.sred_stoim) OVER(PARTITION BY t1.race))::NUMERIC, 4) AS sred_stoim_one,
	ROUND(t3.summa_pokup::NUMERIC / t2.soversh_pokup, 4) AS sred_stoim_all_one
FROM tabl1 AS t1
JOIN tabl2 AS t2 ON t1.race = t2.race
JOIN tabl3 AS t3 ON t2.race = t3.race
ORDER BY t1.all_players_race DESC;
		
