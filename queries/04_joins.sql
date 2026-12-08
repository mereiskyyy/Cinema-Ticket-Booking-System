-- =====================================================================
-- 04_joins.sql — INNER / LEFT / көп кестелі JOIN, өзіндік байланыс
-- =====================================================================

-- 4.1 Залдар және олардың кинотеатры
SELECT c.name AS cinema, c.city, h.name AS hall, h.hall_type, h.capacity
FROM halls h
JOIN cinemas c ON c.cinema_id = h.cinema_id
ORDER BY c.city, h.name;

-- 4.2 Фильмдер және олардың жанрлары (бір жолда, STRING_AGG)
SELECT m.title, STRING_AGG(g.name, ', ' ORDER BY g.name) AS genres
FROM movies m
JOIN movie_genres mg ON mg.movie_id = m.movie_id
JOIN genres g        ON g.genre_id  = mg.genre_id
GROUP BY m.title
ORDER BY m.title;

-- 4.3 Сеанс кестесі: фильм, кинотеатр, зал, уақыт, баға (бір күн)
SELECT c.name AS cinema, h.name AS hall, m.title,
       TO_CHAR(s.start_time, 'HH24:MI') AS start,
       TO_CHAR(s.end_time,   'HH24:MI') AS finish,
       s.format, s.base_price
FROM sessions s
JOIN movies  m ON m.movie_id  = s.movie_id
JOIN halls   h ON h.hall_id   = s.hall_id
JOIN cinemas c ON c.cinema_id = h.cinema_id
WHERE s.start_time::date = DATE '2026-11-27'
ORDER BY c.name, s.start_time;

-- 4.4 Билет толық ақпараты (6 кесте JOIN)
SELECT t.ticket_id,
       cu.first_name || ' ' || cu.last_name AS customer,
       m.title, s.start_time, h.name AS hall,
       se.row_num AS "row", se.seat_num AS seat,
       tt.name AS ticket_type, t.price
FROM tickets t
JOIN bookings     b  ON b.booking_id      = t.booking_id
JOIN customers    cu ON cu.customer_id    = b.customer_id
JOIN sessions     s  ON s.session_id      = t.session_id
JOIN movies       m  ON m.movie_id        = s.movie_id
JOIN halls        h  ON h.hall_id         = s.hall_id
JOIN seats        se ON se.seat_id        = t.seat_id
JOIN ticket_types tt ON tt.ticket_type_id = t.ticket_type_id
ORDER BY t.ticket_id
LIMIT 20;

-- 4.5 Брондау + промокод + төлем (LEFT JOIN — жеңілдік/төлем болмауы мүмкін)
SELECT b.booking_id, b.status, b.total_amount,
       d.code AS promo, p.payment_method, p.status AS payment_status
FROM bookings b
LEFT JOIN discounts d ON d.discount_id = b.discount_id
LEFT JOIN payments  p ON p.booking_id  = b.booking_id
ORDER BY b.booking_id
LIMIT 20;

-- 4.6 Ешқандай брондау жасамаған клиенттер (LEFT JOIN … IS NULL)
SELECT cu.customer_id, cu.first_name, cu.last_name
FROM customers cu
LEFT JOIN bookings b ON b.customer_id = cu.customer_id
WHERE b.booking_id IS NULL;

-- 4.7 Бұл аптада бірде-бір сеанс қойылмаған фильмдер
SELECT m.title, m.release_date
FROM movies m
LEFT JOIN sessions s ON s.movie_id = m.movie_id
WHERE s.session_id IS NULL;

-- 4.8 Кассирлердің сатылымы (тек кассада сатылған брондаулар)
SELECT e.first_name || ' ' || e.last_name AS cashier, c.name AS cinema,
       COUNT(b.booking_id) AS bookings, SUM(b.total_amount) AS sales
FROM employees e
JOIN cinemas  c ON c.cinema_id  = e.cinema_id
JOIN bookings b ON b.employee_id = e.employee_id AND b.status = 'confirmed'
WHERE e.position = 'Кассир'
GROUP BY cashier, c.name
ORDER BY sales DESC;

-- 4.9 Бір клиенттің (id=7) брондау тарихы
SELECT b.booking_id, m.title, s.start_time, b.status, b.total_amount
FROM bookings b
JOIN sessions s ON s.session_id = b.session_id
JOIN movies   m ON m.movie_id   = s.movie_id
WHERE b.customer_id = 7
ORDER BY s.start_time;

-- 4.10 Бір сеанстың (id=1) зал картасы: сатылған/бос орындар
SELECT se.row_num, se.seat_num, se.seat_category,
       CASE WHEN t.ticket_id IS NULL THEN 'бос' ELSE 'сатылған' END AS state
FROM sessions s
JOIN seats se       ON se.hall_id   = s.hall_id
LEFT JOIN tickets t ON t.session_id = s.session_id AND t.seat_id = se.seat_id
WHERE s.session_id = 1
ORDER BY se.row_num, se.seat_num;

-- 4.11 Өзіндік JOIN: бір залда қатар келетін сеанстар арасындағы үзіліс
SELECT a.hall_id, a.session_id AS prev_session, b.session_id AS next_session,
       a.end_time, b.start_time,
       b.start_time - a.end_time AS break_time
FROM sessions a
JOIN sessions b ON b.hall_id = a.hall_id
               AND b.start_time = (SELECT MIN(x.start_time) FROM sessions x
                                   WHERE x.hall_id = a.hall_id AND x.start_time > a.start_time)
WHERE a.start_time::date = DATE '2026-11-28'
ORDER BY a.hall_id, a.start_time;

-- 4.12 Жанр бойынша сатылған билеттер (көп-көпке JOIN)
SELECT g.name AS genre, COUNT(t.ticket_id) AS tickets
FROM genres g
JOIN movie_genres mg ON mg.genre_id  = g.genre_id
JOIN sessions s      ON s.movie_id   = mg.movie_id
JOIN tickets t       ON t.session_id = s.session_id
GROUP BY g.name
ORDER BY tickets DESC;
