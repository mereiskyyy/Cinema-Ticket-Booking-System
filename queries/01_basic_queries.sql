-- =====================================================================
-- 01_basic_queries.sql — негізгі SELECT сұраныстары
-- =====================================================================

-- 1.1 Желідегі барлық кинотеатрлар
SELECT cinema_id, name, city, address, phone
FROM cinemas
ORDER BY city;

-- 1.2 Барлық залдар және сыйымдылығы
SELECT hall_id, cinema_id, name, hall_type, capacity
FROM halls
ORDER BY cinema_id, hall_id;

-- 1.3 Фильмдер тізімі (рейтинг бойынша кему ретімен)
SELECT title, duration_min, age_rating, release_date, imdb_rating
FROM movies
ORDER BY imdb_rating DESC;

-- 1.4 Фильм ұзақтығын сағат:минут форматында шығару
SELECT title,
       duration_min,
       (duration_min / 60) || ' сағ ' || (duration_min % 60) || ' мин' AS duration_text
FROM movies
ORDER BY duration_min DESC;

-- 1.5 Жанрлар анықтамалығы
SELECT genre_id, name FROM genres ORDER BY name;

-- 1.6 Билет түрлері және көбейткіштері
SELECT name, price_multiplier,
       (100 - price_multiplier * 100)::INT || '%' AS discount_vs_adult
FROM ticket_types
ORDER BY price_multiplier DESC;

-- 1.7 Белсенді промокодтар
SELECT code, description, discount_percent, valid_from, valid_to
FROM discounts
WHERE is_active = TRUE
ORDER BY discount_percent DESC;

-- 1.8 Қызметкерлер (толық аты-жөні)
SELECT employee_id,
       first_name || ' ' || last_name AS full_name,
       position, salary
FROM employees
ORDER BY salary DESC;

-- 1.9 Алғашқы 10 клиент
SELECT customer_id, first_name, last_name, email
FROM customers
ORDER BY customer_id
LIMIT 10;

-- 1.10 Сеанстардың алғашқы 15-і (уақыт бойынша)
SELECT session_id, movie_id, hall_id, start_time, end_time, format, base_price
FROM sessions
ORDER BY start_time
LIMIT 15;

-- 1.11 Фильмдер шығарылған елдер (қайталанбайтын)
SELECT DISTINCT country FROM movies ORDER BY country;

-- 1.12 Клиенттің жасы
SELECT first_name, last_name, birth_date,
       DATE_PART('year', AGE(DATE '2026-11-23', birth_date))::INT AS age
FROM customers
ORDER BY birth_date
LIMIT 10;
