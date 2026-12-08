-- =====================================================================
-- 03_aggregation.sql — COUNT, SUM, AVG, MIN, MAX, GROUP BY, HAVING
-- =====================================================================

-- 3.1 Жалпы көрсеткіштер
SELECT (SELECT COUNT(*) FROM sessions)                       AS total_sessions,
       (SELECT COUNT(*) FROM tickets)                        AS tickets_sold,
       (SELECT SUM(amount) FROM payments WHERE status='completed') AS revenue_kzt,
       (SELECT COUNT(*) FROM customers)                      AS customers;

-- 3.2 Әр кинотеатрдағы зал саны және жалпы орын
SELECT cinema_id, COUNT(*) AS halls, SUM(capacity) AS total_seats
FROM halls
GROUP BY cinema_id
ORDER BY cinema_id;

-- 3.3 Брондау күйлері бойынша бөлу
SELECT status, COUNT(*) AS bookings, SUM(total_amount) AS amount
FROM bookings
GROUP BY status
ORDER BY bookings DESC;

-- 3.4 Төлем әдістері бойынша түсім
SELECT payment_method,
       COUNT(*)              AS payments,
       SUM(amount)           AS revenue,
       ROUND(AVG(amount), 0) AS avg_check
FROM payments
WHERE status = 'completed'
GROUP BY payment_method
ORDER BY revenue DESC;

-- 3.5 Билет түрлері бойынша сатылым
SELECT ticket_type_id, COUNT(*) AS tickets, SUM(price) AS revenue,
       MIN(price) AS min_price, MAX(price) AS max_price
FROM tickets
GROUP BY ticket_type_id
ORDER BY tickets DESC;

-- 3.6 Күн бойынша сеанс саны және орташа баға
SELECT start_time::date AS day,
       COUNT(*)                 AS sessions,
       ROUND(AVG(base_price),0) AS avg_price
FROM sessions
GROUP BY start_time::date
ORDER BY day;

-- 3.7 Ең көп сеанс қойылған фильмдер (5-тен көп)
SELECT movie_id, COUNT(*) AS sessions
FROM sessions
GROUP BY movie_id
HAVING COUNT(*) > 5
ORDER BY sessions DESC;

-- 3.8 Бір брондаудағы орташа билет саны
SELECT ROUND(AVG(cnt), 2) AS avg_tickets_per_booking, MAX(cnt) AS max_tickets
FROM (SELECT booking_id, COUNT(*) AS cnt FROM tickets GROUP BY booking_id) x;

-- 3.9 Лауазым бойынша жалақы статистикасы
SELECT position, COUNT(*) AS staff,
       MIN(salary) AS min_salary, MAX(salary) AS max_salary,
       ROUND(AVG(salary), 0) AS avg_salary
FROM employees
GROUP BY position;

-- 3.10 Ең белсенді 10 клиент (брондау саны бойынша)
SELECT customer_id, COUNT(*) AS bookings, SUM(total_amount) AS spent
FROM bookings
WHERE status = 'confirmed'
GROUP BY customer_id
ORDER BY spent DESC
LIMIT 10;

-- 3.11 Промокодтар қанша рет қолданылды
SELECT discount_id, COUNT(*) AS used_times
FROM bookings
WHERE discount_id IS NOT NULL AND status <> 'cancelled'
GROUP BY discount_id
ORDER BY used_times DESC;

-- 3.12 Орын категориялары бойынша зал құрылымы
SELECT hall_id, seat_category, COUNT(*) AS seats
FROM seats
GROUP BY hall_id, seat_category
ORDER BY hall_id, seat_category;
