-- =====================================================================
-- 05_case_update_delete.sql — CASE, INSERT, UPDATE, DELETE,
-- бизнес-функциялар (сеанс құру, орын таңдау, брондау, жеңілдік)
-- Барлық өзгерістер транзакция ішінде, соңында ROLLBACK —
-- аналитика деректері бұзылмауы үшін. Сақтау керек болса COMMIT жазыңыз.
-- =====================================================================

-- ---------- CASE ----------

-- 5.1 Фильмдерді ұзақтығы бойынша санаттау
SELECT title, duration_min,
       CASE WHEN duration_min < 100 THEN 'Қысқа'
            WHEN duration_min < 150 THEN 'Орташа'
            ELSE 'Ұзақ' END AS length_category
FROM movies
ORDER BY duration_min;

-- 5.2 Сеанс уақытын тәулік бөлігіне бөлу
SELECT session_id, start_time,
       CASE WHEN EXTRACT(HOUR FROM start_time) < 12 THEN 'Таңғы'
            WHEN EXTRACT(HOUR FROM start_time) < 17 THEN 'Күндізгі'
            WHEN EXTRACT(HOUR FROM start_time) < 21 THEN 'Кешкі'
            ELSE 'Түнгі' END AS day_part
FROM sessions
ORDER BY start_time
LIMIT 15;

-- 5.3 Сеанстардың толтырылу деңгейі
SELECT session_id, title, occupancy_pct,
       CASE WHEN occupancy_pct >= 70 THEN 'Жоғары'
            WHEN occupancy_pct >= 35 THEN 'Орташа'
            ELSE 'Төмен' END AS demand
FROM v_session_occupancy
ORDER BY occupancy_pct DESC
LIMIT 15;

-- 5.4 Клиенттерді жас тобына бөлу (CASE + GROUP BY)
SELECT CASE WHEN AGE(DATE '2026-11-23', birth_date) < INTERVAL '14 years' THEN '1. Бала (<14)'
            WHEN AGE(DATE '2026-11-23', birth_date) < INTERVAL '25 years' THEN '2. Жастар (14–24)'
            WHEN AGE(DATE '2026-11-23', birth_date) < INTERVAL '45 years' THEN '3. Ересек (25–44)'
            WHEN AGE(DATE '2026-11-23', birth_date) < INTERVAL '63 years' THEN '4. Орта жас (45–62)'
            ELSE '5. Зейнеткер (63+)' END AS age_group,
       COUNT(*) AS customers
FROM customers
GROUP BY age_group
ORDER BY age_group;

-- 5.5 Демалыс / жұмыс күндері бойынша сатылым (шартты агрегация)
SELECT COUNT(*) FILTER (WHERE EXTRACT(ISODOW FROM s.start_time) >= 5) AS weekend_tickets,
       COUNT(*) FILTER (WHERE EXTRACT(ISODOW FROM s.start_time) <  5) AS weekday_tickets,
       SUM(CASE WHEN tt.name = 'Бала' THEN 1 ELSE 0 END)               AS child_tickets
FROM tickets t
JOIN sessions s      ON s.session_id      = t.session_id
JOIN ticket_types tt ON tt.ticket_type_id = t.ticket_type_id;

-- ---------- INSERT / UPDATE / DELETE ----------
BEGIN;

-- 5.6 Жаңа фильм қосу және жанр байланыстыру
INSERT INTO movies (title, duration_min, age_rating, release_date, country, language, imdb_rating)
VALUES ('Көшпенділер 2', 128, '12+', '2026-11-30', 'Қазақстан', 'Қазақ', 7.6)
RETURNING movie_id;

INSERT INTO movie_genres (movie_id, genre_id)
SELECT m.movie_id, g.genre_id FROM movies m, genres g
WHERE m.title = 'Көшпенділер 2' AND g.name IN ('Тарихи', 'Экшн');

-- 5.7 СЕАНС КЕСТЕСІН ҚҰРУ: жаңа фильмге 30 қарашаға сеанс қою
INSERT INTO sessions (movie_id, hall_id, start_time, end_time, format, base_price)
SELECT movie_id, 1, TIMESTAMP '2026-11-30 19:00',
       TIMESTAMP '2026-11-30 19:00' + duration_min * INTERVAL '1 minute', '2D', 2500
FROM movies WHERE title = 'Көшпенділер 2'
RETURNING session_id;

-- 5.8 Триггер тексеру: сол залға қиылысатын сеанс → ҚАТЕ (savepoint арқылы)
SAVEPOINT sp_overlap;
DO $$ BEGIN
  INSERT INTO sessions (movie_id, hall_id, start_time, end_time, format, base_price)
  VALUES (1, 1, '2026-11-30 20:00', '2026-11-30 22:46', '2D', 2500);
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Күткендей қате: %', SQLERRM;
END $$;
ROLLBACK TO sp_overlap;

-- 5.9 ОРЫН ТАҢДАУ: жаңа сеанстағы бос орындар (алғашқы 10)
SELECT * FROM get_free_seats((SELECT MAX(session_id) FROM sessions)) LIMIT 10;

-- 5.10 БРОНДАУ + БИЛЕТ САТУ + ЖЕҢІЛДІК: 2 ересек + 2 бала, FAMILY25 промокоды
--      (4-қатар 5–8 орындар; seat_id мәндерін алдымен get_free_seats-тен аламыз)
SELECT book_tickets(
    7,
    (SELECT MAX(session_id) FROM sessions),
    ARRAY(SELECT seat_id FROM get_free_seats((SELECT MAX(session_id) FROM sessions))
          WHERE row_num = 4 AND seat_num BETWEEN 5 AND 8 ORDER BY seat_num),
    ARRAY[1, 1, 3, 3],
    'FAMILY25',
    NULL) AS new_booking_id;

SELECT b.booking_id, b.status, b.total_amount, d.code,
       (SELECT SUM(price) FROM tickets t WHERE t.booking_id = b.booking_id) AS before_discount
FROM bookings b LEFT JOIN discounts d ON d.discount_id = b.discount_id
WHERE b.booking_id = (SELECT MAX(booking_id) FROM bookings);

-- 5.11 Сол орынды қайта сату әрекеті → UNIQUE(session_id, seat_id) қатесі
SAVEPOINT sp_double;
DO $$ BEGIN
  INSERT INTO tickets (booking_id, session_id, seat_id, ticket_type_id, price)
  SELECT booking_id, session_id, seat_id, 1, 2500 FROM tickets
  WHERE booking_id = (SELECT MAX(booking_id) FROM bookings) LIMIT 1;
EXCEPTION WHEN unique_violation THEN RAISE NOTICE 'Орын бос емес: %', SQLERRM;
END $$;
ROLLBACK TO sp_double;

-- 5.12 Төлем қабылдау → брондау 'confirmed' болады
SELECT pay_booking((SELECT MAX(booking_id) FROM bookings), 'kaspi');
SELECT booking_id, status FROM bookings WHERE booking_id = (SELECT MAX(booking_id) FROM bookings);

-- 5.13 UPDATE: Black Friday күндеріндегі кешкі сеанстар бағасын 10%-ға арттыру
UPDATE sessions
SET base_price = ROUND(base_price * 1.10)
WHERE start_time::date BETWEEN '2026-11-27' AND '2026-11-29'
  AND EXTRACT(HOUR FROM start_time) >= 19
  AND NOT EXISTS (SELECT 1 FROM tickets t WHERE t.session_id = sessions.session_id);

-- 5.14 UPDATE + CASE: кассирлер жалақысын еңбек өтіліне қарай индекстеу
UPDATE employees
SET salary = salary * CASE WHEN hire_date < DATE '2020-01-01' THEN 1.10
                           WHEN hire_date < DATE '2024-01-01' THEN 1.07
                           ELSE 1.05 END
WHERE position = 'Кассир'
RETURNING employee_id, first_name, hire_date, salary;

-- 5.15 UPDATE: мерзімі өткен промокодтарды өшіру
UPDATE discounts SET is_active = FALSE
WHERE valid_to < DATE '2026-11-23' AND is_active = TRUE;

-- 5.16 БОЛДЫРМАУ: брондауды cancel ету (билеттер өшеді, төлем қайтарылады)
SELECT cancel_booking((SELECT MAX(booking_id) FROM bookings));
SELECT b.status, p.status AS payment_status,
       (SELECT COUNT(*) FROM tickets t WHERE t.booking_id = b.booking_id) AS tickets_left
FROM bookings b JOIN payments p ON p.booking_id = b.booking_id
WHERE b.booking_id = (SELECT MAX(booking_id) FROM bookings);

-- 5.17 DELETE: сеансы басталып кеткен, бірақ төленбеген (pending) брондауларды тазалау
DELETE FROM bookings b
USING sessions s
WHERE b.session_id = s.session_id
  AND b.status = 'pending'
  AND s.start_time < TIMESTAMP '2026-11-30 00:00'
RETURNING b.booking_id;    -- билеттері ON DELETE CASCADE арқылы өшеді

-- 5.18 DELETE: ешбір брондауы жоқ клиенттерді жою
DELETE FROM customers c
WHERE NOT EXISTS (SELECT 1 FROM bookings b WHERE b.customer_id = c.customer_id);

ROLLBACK;   -- барлық демо-өзгерістерді қайтару
