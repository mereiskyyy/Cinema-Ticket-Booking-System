-- =====================================================================
-- 02_filtering.sql — WHERE, BETWEEN, IN, LIKE, IS NULL сүзгілері
-- =====================================================================

-- 2.1 Рейтингі 8.0-ден жоғары фильмдер
SELECT title, imdb_rating FROM movies
WHERE imdb_rating >= 8.0
ORDER BY imdb_rating DESC;

-- 2.2 Қазақстанда түсірілген фильмдер
SELECT title, release_date, language FROM movies
WHERE country = 'Қазақстан';

-- 2.3 Балаларға арналған фильмдер (0+ және 6+)
SELECT title, age_rating FROM movies
WHERE age_rating IN ('0+', '6+');

-- 2.4 Ұзақтығы 2–3 сағат аралығындағы фильмдер
SELECT title, duration_min FROM movies
WHERE duration_min BETWEEN 120 AND 180
ORDER BY duration_min;

-- 2.5 Атауында 'in' бар фильмдер (регистрге тәуелсіз)
SELECT title FROM movies
WHERE title ILIKE '%in%';

-- 2.6 28 қарашадағы кешкі сеанстар (18:00-ден кейін)
SELECT session_id, movie_id, hall_id, start_time, base_price
FROM sessions
WHERE start_time::date = DATE '2026-11-28'
  AND start_time::time >= TIME '18:00'
ORDER BY start_time;

-- 2.7 Бағасы 4000 ₸-ден жоғары сеанстар (VIP / IMAX)
SELECT session_id, hall_id, format, base_price FROM sessions
WHERE base_price > 4000
ORDER BY base_price DESC
LIMIT 20;

-- 2.8 Онлайн брондаулар (кассир қатыспаған)
SELECT booking_id, customer_id, booking_time, total_amount
FROM bookings
WHERE employee_id IS NULL
ORDER BY booking_time
LIMIT 20;

-- 2.9 Болдырылмаған брондаулар
SELECT booking_id, customer_id, session_id, total_amount
FROM bookings
WHERE status = 'cancelled';

-- 2.10 Промокод қолданылған брондаулар
SELECT booking_id, discount_id, total_amount FROM bookings
WHERE discount_id IS NOT NULL
LIMIT 20;

-- 2.11 mail.kz поштасы бар клиенттер, 2000 жылдан кейін туғандар
SELECT first_name, last_name, email, birth_date FROM customers
WHERE email LIKE '%@mail.kz'
  AND birth_date > DATE '2000-01-01'
ORDER BY birth_date;

-- 2.12 Kaspi арқылы төленген, 10 000 ₸-ден асатын төлемдер
SELECT payment_id, booking_id, amount, payment_time FROM payments
WHERE payment_method = 'kaspi' AND amount > 10000 AND status = 'completed'
ORDER BY amount DESC;

-- 2.13 Демалыс күндердегі сеанстар (сенбі=6, жексенбі=0)
SELECT session_id, start_time, TO_CHAR(start_time, 'Day') AS weekday
FROM sessions
WHERE EXTRACT(DOW FROM start_time) IN (0, 6)
ORDER BY start_time
LIMIT 20;
