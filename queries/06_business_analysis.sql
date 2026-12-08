-- =====================================================================
-- 06_business_analysis.sql — аналитикалық есептер
-- 1) Фильмдердің кассалық жиыны
-- 2) Залдардың толтырылу пайызы
-- 3) Ең танымал сеанс уақыттары
-- + қосымша: CTE, терезе функциялары (RANK, SUM OVER, LAG)
-- Түсім = 'completed' төлемдер (жеңілдік шегерілгеннен кейінгі нақты ақша)
-- =====================================================================

-- ============ 1. ФИЛЬМДЕРДІҢ КАССАЛЫҚ ЖИЫНЫ ============

-- 6.1 Фильмдер рейтингі: түсім, билет, үлес %, орны (RANK)
WITH movie_revenue AS (
    SELECT m.movie_id, m.title,
           COUNT(DISTINCT s.session_id) AS sessions,
           SUM(p.amount)                AS revenue
    FROM movies m
    JOIN sessions s ON s.movie_id   = m.movie_id
    JOIN bookings b ON b.session_id = s.session_id AND b.status = 'confirmed'
    JOIN payments p ON p.booking_id = b.booking_id AND p.status = 'completed'
    GROUP BY m.movie_id, m.title
),
movie_tickets AS (
    SELECT s.movie_id, COUNT(t.ticket_id) AS tickets
    FROM sessions s JOIN tickets t ON t.session_id = s.session_id
    JOIN bookings b ON b.booking_id = t.booking_id AND b.status = 'confirmed'
    GROUP BY s.movie_id
)
SELECT RANK() OVER (ORDER BY r.revenue DESC)              AS rank,
       r.title, r.sessions, mt.tickets,
       r.revenue                                          AS box_office_kzt,
       ROUND(r.revenue / mt.tickets)                      AS avg_ticket_kzt,
       ROUND(100.0 * r.revenue / SUM(r.revenue) OVER (), 1) AS share_pct
FROM movie_revenue r
JOIN movie_tickets mt ON mt.movie_id = r.movie_id
ORDER BY rank;

-- 6.2 Кинотеатр бойынша кассалық жиын
SELECT c.name AS cinema, c.city,
       COUNT(DISTINCT b.booking_id) AS bookings,
       SUM(p.amount)                AS revenue_kzt
FROM cinemas c
JOIN halls h    ON h.cinema_id  = c.cinema_id
JOIN sessions s ON s.hall_id    = h.hall_id
JOIN bookings b ON b.session_id = s.session_id
JOIN payments p ON p.booking_id = b.booking_id AND p.status = 'completed'
GROUP BY c.name, c.city
ORDER BY revenue_kzt DESC;

-- 6.3 Әр кинотеатрдағы ТОП-3 фильм (PARTITION BY)
SELECT * FROM (
    SELECT c.name AS cinema, m.title, SUM(p.amount) AS revenue,
           ROW_NUMBER() OVER (PARTITION BY c.name ORDER BY SUM(p.amount) DESC) AS pos
    FROM payments p
    JOIN bookings b ON b.booking_id = p.booking_id
    JOIN sessions s ON s.session_id = b.session_id
    JOIN movies   m ON m.movie_id   = s.movie_id
    JOIN halls    h ON h.hall_id    = s.hall_id
    JOIN cinemas  c ON c.cinema_id  = h.cinema_id
    WHERE p.status = 'completed'
    GROUP BY c.name, m.title
) x
WHERE pos <= 3
ORDER BY cinema, pos;

-- 6.4 Күнделікті түсім және жинақталған сома (running total), өсім %
SELECT day, revenue,
       SUM(revenue) OVER (ORDER BY day) AS cumulative,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY day))
             / LAG(revenue) OVER (ORDER BY day), 1) AS growth_pct
FROM (
    SELECT s.start_time::date AS day, SUM(p.amount) AS revenue
    FROM payments p
    JOIN bookings b ON b.booking_id = p.booking_id
    JOIN sessions s ON s.session_id = b.session_id
    WHERE p.status = 'completed'
    GROUP BY s.start_time::date
) d
ORDER BY day;

-- 6.5 Жанр бойынша кассалық жиын (көп жанрлы фильм әр жанрға толық есептеледі)
SELECT g.name AS genre, SUM(p.amount) AS revenue_kzt
FROM genres g
JOIN movie_genres mg ON mg.genre_id  = g.genre_id
JOIN sessions s      ON s.movie_id   = mg.movie_id
JOIN bookings b      ON b.session_id = s.session_id
JOIN payments p      ON p.booking_id = b.booking_id AND p.status = 'completed'
GROUP BY g.name
ORDER BY revenue_kzt DESC;

-- 6.6 Жеңілдіктердің әсері: жалпы сома, нақты түсім, берілген жеңілдік
WITH bk AS (
    SELECT b.booking_id, b.discount_id, b.total_amount, SUM(t.price) AS gross
    FROM bookings b
    JOIN tickets t ON t.booking_id = b.booking_id
    WHERE b.status = 'confirmed'
    GROUP BY b.booking_id, b.discount_id, b.total_amount
)
SELECT COALESCE(d.code, 'Жеңілдіксіз')       AS promo,
       COUNT(*)                               AS bookings,
       SUM(bk.gross)                          AS gross_kzt,
       SUM(bk.total_amount)                   AS net_kzt,
       SUM(bk.gross - bk.total_amount)        AS discount_given_kzt
FROM bk
LEFT JOIN discounts d ON d.discount_id = bk.discount_id
GROUP BY promo
ORDER BY bookings DESC;

-- ============ 2. ЗАЛДАРДЫҢ ТОЛТЫРЫЛУ ПАЙЫЗЫ ============

-- 6.7 Әр зал бойынша орташа толтырылу (сатылған орын / сеанстар × сыйымдылық)
SELECT c.name AS cinema, h.name AS hall, h.hall_type, h.capacity,
       COUNT(DISTINCT s.session_id)                         AS sessions,
       COUNT(t.ticket_id)                                   AS sold_seats,
       COUNT(DISTINCT s.session_id) * h.capacity            AS available_seats,
       ROUND(100.0 * COUNT(t.ticket_id)
             / (COUNT(DISTINCT s.session_id) * h.capacity), 1) AS occupancy_pct
FROM halls h
JOIN cinemas c       ON c.cinema_id  = h.cinema_id
JOIN sessions s      ON s.hall_id    = h.hall_id
LEFT JOIN tickets t  ON t.session_id = s.session_id
GROUP BY c.name, h.hall_id, h.name, h.hall_type, h.capacity
ORDER BY occupancy_pct DESC;

-- 6.8 Зал түрі бойынша толтырылу
SELECT h.hall_type,
       ROUND(100.0 * SUM(v.sold_seats) / SUM(v.capacity), 1) AS occupancy_pct,
       COUNT(*) AS sessions
FROM v_session_occupancy v
JOIN halls h ON h.hall_id = v.hall_id
GROUP BY h.hall_type
ORDER BY occupancy_pct DESC;

-- 6.9 Ең толы 10 сеанс (sold out-қа жақын)
SELECT session_id, cinema_name, hall_name, title, start_time,
       sold_seats, capacity, occupancy_pct
FROM v_session_occupancy
ORDER BY occupancy_pct DESC, start_time
LIMIT 10;

-- 6.10 Толтырылуы 15%-дан төмен сеанстар (кестені оңтайландыру үшін)
SELECT cinema_name, hall_name, title, start_time, sold_seats, capacity, occupancy_pct
FROM v_session_occupancy
WHERE occupancy_pct < 15
ORDER BY occupancy_pct, start_time;

-- ============ 3. ЕҢ ТАНЫМАЛ СЕАНС УАҚЫТТАРЫ ============

-- 6.11 Басталу уақыты бойынша: билет саны, орташа толтырылу, түсім
SELECT TO_CHAR(v.start_time, 'HH24:MI')           AS start_slot,
       COUNT(*)                                    AS sessions,
       SUM(v.sold_seats)                           AS tickets,
       ROUND(AVG(v.occupancy_pct), 1)              AS avg_occupancy_pct,
       RANK() OVER (ORDER BY SUM(v.sold_seats) DESC) AS popularity_rank
FROM v_session_occupancy v
GROUP BY start_slot
ORDER BY start_slot;

-- 6.12 Апта күні × уақыт матрицасы (сатылған билеттер)
SELECT TO_CHAR(s.start_time, 'ID. Dy') AS weekday,
       COUNT(*) FILTER (WHERE EXTRACT(HOUR FROM s.start_time) = 10) AS "10:00",
       COUNT(*) FILTER (WHERE EXTRACT(HOUR FROM s.start_time) = 13) AS "13:00",
       COUNT(*) FILTER (WHERE EXTRACT(HOUR FROM s.start_time) = 16) AS "16:00",
       COUNT(*) FILTER (WHERE EXTRACT(HOUR FROM s.start_time) = 19) AS "19:00",
       COUNT(*) FILTER (WHERE EXTRACT(HOUR FROM s.start_time) = 22) AS "22:00",
       COUNT(*) AS total
FROM tickets t
JOIN sessions s ON s.session_id = t.session_id
GROUP BY weekday
ORDER BY weekday;

-- 6.13 Жұмыс күні vs демалыс (жұма–жексенбі) орташа толтырылу
SELECT CASE WHEN EXTRACT(ISODOW FROM start_time) >= 5 THEN 'Жұма–Жексенбі'
            ELSE 'Дүйсенбі–Бейсенбі' END AS period,
       COUNT(*) AS sessions,
       ROUND(AVG(occupancy_pct), 1) AS avg_occupancy_pct
FROM v_session_occupancy
GROUP BY period;

-- 6.14 Әр уақыт слотындағы ең көп көрілген фильм
SELECT DISTINCT ON (slot) slot, title, tickets
FROM (
    SELECT TO_CHAR(start_time, 'HH24:MI') AS slot, title, SUM(sold_seats) AS tickets
    FROM v_session_occupancy
    GROUP BY slot, title
) x
ORDER BY slot, tickets DESC;

-- ============ ҚОСЫМША ============

-- 6.15 Онлайн vs касса үлесі
SELECT CASE WHEN employee_id IS NULL THEN 'Онлайн' ELSE 'Касса' END AS channel,
       COUNT(*) AS bookings,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS share_pct
FROM bookings
WHERE status = 'confirmed'
GROUP BY channel;

-- 6.16 Брондаудың болдырылмау деңгейі (cancellation rate) фильм бойынша
SELECT m.title,
       COUNT(*) AS bookings,
       COUNT(*) FILTER (WHERE b.status = 'cancelled') AS cancelled,
       ROUND(100.0 * COUNT(*) FILTER (WHERE b.status = 'cancelled') / COUNT(*), 1) AS cancel_rate_pct
FROM bookings b
JOIN sessions s ON s.session_id = b.session_id
JOIN movies   m ON m.movie_id   = s.movie_id
GROUP BY m.title
ORDER BY cancel_rate_pct DESC;
