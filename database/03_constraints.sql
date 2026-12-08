-- =====================================================================
-- 03_constraints.sql — тұтастық шектеулері, индекстер, триггерлер,
-- бизнес-функциялар (деректер енгізілгеннен кейін іске қосылады)
-- =====================================================================

-- ---------- FOREIGN KEY ----------
ALTER TABLE halls        ADD CONSTRAINT fk_halls_cinema      FOREIGN KEY (cinema_id)   REFERENCES cinemas(cinema_id)   ON DELETE CASCADE;
ALTER TABLE seats        ADD CONSTRAINT fk_seats_hall        FOREIGN KEY (hall_id)     REFERENCES halls(hall_id)       ON DELETE CASCADE;
ALTER TABLE movie_genres ADD CONSTRAINT fk_mg_movie          FOREIGN KEY (movie_id)    REFERENCES movies(movie_id)     ON DELETE CASCADE;
ALTER TABLE movie_genres ADD CONSTRAINT fk_mg_genre          FOREIGN KEY (genre_id)    REFERENCES genres(genre_id)     ON DELETE CASCADE;
ALTER TABLE employees    ADD CONSTRAINT fk_emp_cinema        FOREIGN KEY (cinema_id)   REFERENCES cinemas(cinema_id);
ALTER TABLE sessions     ADD CONSTRAINT fk_sessions_movie    FOREIGN KEY (movie_id)    REFERENCES movies(movie_id);
ALTER TABLE sessions     ADD CONSTRAINT fk_sessions_hall     FOREIGN KEY (hall_id)     REFERENCES halls(hall_id);
ALTER TABLE bookings     ADD CONSTRAINT fk_bookings_customer FOREIGN KEY (customer_id) REFERENCES customers(customer_id);
ALTER TABLE bookings     ADD CONSTRAINT fk_bookings_session  FOREIGN KEY (session_id)  REFERENCES sessions(session_id);
ALTER TABLE bookings     ADD CONSTRAINT fk_bookings_employee FOREIGN KEY (employee_id) REFERENCES employees(employee_id) ON DELETE SET NULL;
ALTER TABLE bookings     ADD CONSTRAINT fk_bookings_discount FOREIGN KEY (discount_id) REFERENCES discounts(discount_id) ON DELETE SET NULL;
ALTER TABLE tickets      ADD CONSTRAINT fk_tickets_booking   FOREIGN KEY (booking_id)  REFERENCES bookings(booking_id)   ON DELETE CASCADE;
ALTER TABLE tickets      ADD CONSTRAINT fk_tickets_session   FOREIGN KEY (session_id)  REFERENCES sessions(session_id);
ALTER TABLE tickets      ADD CONSTRAINT fk_tickets_seat      FOREIGN KEY (seat_id)     REFERENCES seats(seat_id);
ALTER TABLE tickets      ADD CONSTRAINT fk_tickets_type      FOREIGN KEY (ticket_type_id) REFERENCES ticket_types(ticket_type_id);
ALTER TABLE payments     ADD CONSTRAINT fk_payments_booking  FOREIGN KEY (booking_id)  REFERENCES bookings(booking_id)   ON DELETE CASCADE;

-- ---------- UNIQUE ----------
ALTER TABLE cinemas      ADD CONSTRAINT uq_cinema_name      UNIQUE (name);
ALTER TABLE halls        ADD CONSTRAINT uq_hall_name        UNIQUE (cinema_id, name);
ALTER TABLE seats        ADD CONSTRAINT uq_seat_position    UNIQUE (hall_id, row_num, seat_num);
ALTER TABLE genres       ADD CONSTRAINT uq_genre_name       UNIQUE (name);
ALTER TABLE employees    ADD CONSTRAINT uq_employee_email   UNIQUE (email);
ALTER TABLE customers    ADD CONSTRAINT uq_customer_email   UNIQUE (email);
ALTER TABLE discounts    ADD CONSTRAINT uq_discount_code    UNIQUE (code);
ALTER TABLE ticket_types ADD CONSTRAINT uq_ticket_type_name UNIQUE (name);
-- Бір сеансқа бір орын тек бір рет сатылады (екі рет брондаудан қорғаныс)
ALTER TABLE tickets      ADD CONSTRAINT uq_ticket_session_seat UNIQUE (session_id, seat_id);
-- Бір брондауға бір ғана төлем
ALTER TABLE payments     ADD CONSTRAINT uq_payment_booking  UNIQUE (booking_id);

-- ---------- CHECK ----------
ALTER TABLE halls     ADD CONSTRAINT chk_hall_type     CHECK (hall_type IN ('Standard','VIP','IMAX'));
ALTER TABLE halls     ADD CONSTRAINT chk_hall_capacity CHECK (capacity > 0);
ALTER TABLE seats     ADD CONSTRAINT chk_seat_pos      CHECK (row_num > 0 AND seat_num > 0);
ALTER TABLE seats     ADD CONSTRAINT chk_seat_category CHECK (seat_category IN ('standard','vip','sofa'));
ALTER TABLE movies    ADD CONSTRAINT chk_movie_duration CHECK (duration_min BETWEEN 30 AND 300);
ALTER TABLE movies    ADD CONSTRAINT chk_age_rating    CHECK (age_rating IN ('0+','6+','12+','16+','18+'));
ALTER TABLE movies    ADD CONSTRAINT chk_imdb          CHECK (imdb_rating BETWEEN 0 AND 10);
ALTER TABLE employees ADD CONSTRAINT chk_emp_salary    CHECK (salary > 0);
ALTER TABLE employees ADD CONSTRAINT chk_emp_position  CHECK (position IN ('Менеджер','Кассир','Администратор'));
ALTER TABLE sessions  ADD CONSTRAINT chk_session_time  CHECK (end_time > start_time);
ALTER TABLE sessions  ADD CONSTRAINT chk_session_price CHECK (base_price > 0);
ALTER TABLE sessions  ADD CONSTRAINT chk_session_format CHECK (format IN ('2D','3D','IMAX'));
ALTER TABLE customers ADD CONSTRAINT chk_customer_email CHECK (email LIKE '%_@_%._%');
ALTER TABLE discounts ADD CONSTRAINT chk_discount_pct  CHECK (discount_percent > 0 AND discount_percent <= 100);
ALTER TABLE discounts ADD CONSTRAINT chk_discount_dates CHECK (valid_to >= valid_from);
ALTER TABLE ticket_types ADD CONSTRAINT chk_multiplier CHECK (price_multiplier > 0 AND price_multiplier <= 2);
ALTER TABLE bookings  ADD CONSTRAINT chk_booking_status CHECK (status IN ('pending','confirmed','cancelled'));
ALTER TABLE bookings  ADD CONSTRAINT chk_booking_total CHECK (total_amount >= 0);
ALTER TABLE tickets   ADD CONSTRAINT chk_ticket_price  CHECK (price >= 0);
ALTER TABLE payments  ADD CONSTRAINT chk_payment_amount CHECK (amount >= 0);
ALTER TABLE payments  ADD CONSTRAINT chk_payment_method CHECK (payment_method IN ('card','cash','kaspi'));
ALTER TABLE payments  ADD CONSTRAINT chk_payment_status CHECK (status IN ('completed','refunded'));

-- ---------- ИНДЕКСТЕР (жиі JOIN/WHERE бағандары) ----------
CREATE INDEX idx_sessions_start   ON sessions(start_time);
CREATE INDEX idx_sessions_movie   ON sessions(movie_id);
CREATE INDEX idx_sessions_hall    ON sessions(hall_id);
CREATE INDEX idx_bookings_session ON bookings(session_id);
CREATE INDEX idx_bookings_customer ON bookings(customer_id);
CREATE INDEX idx_tickets_booking  ON tickets(booking_id);
CREATE INDEX idx_seats_hall       ON seats(hall_id);

-- =====================================================================
-- ТРИГГЕРЛЕР
-- =====================================================================

-- T1. Бір залда сеанстар уақыт бойынша қиылыспауы керек (сеанс кестесін құру)
CREATE OR REPLACE FUNCTION fn_check_session_overlap() RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM sessions s
        WHERE s.hall_id = NEW.hall_id
          AND s.session_id <> COALESCE(NEW.session_id, -1)
          AND NEW.start_time < s.end_time
          AND NEW.end_time   > s.start_time
    ) THEN
        RAISE EXCEPTION 'Зал % бұл уақытта бос емес (% – %)', NEW.hall_id, NEW.start_time, NEW.end_time;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_session_overlap
BEFORE INSERT OR UPDATE ON sessions
FOR EACH ROW EXECUTE FUNCTION fn_check_session_overlap();

-- T2. Билеттегі орын сол сеанстың залына тиесілі болуы керек
CREATE OR REPLACE FUNCTION fn_check_ticket_seat() RETURNS TRIGGER AS $$
BEGIN
    IF (SELECT hall_id FROM seats WHERE seat_id = NEW.seat_id)
       <> (SELECT hall_id FROM sessions WHERE session_id = NEW.session_id) THEN
        RAISE EXCEPTION 'Орын % сеанс % залына жатпайды', NEW.seat_id, NEW.session_id;
    END IF;
    IF (SELECT session_id FROM bookings WHERE booking_id = NEW.booking_id) <> NEW.session_id THEN
        RAISE EXCEPTION 'Билет сеансы брондау сеансымен сәйкес емес';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_ticket_seat
BEFORE INSERT OR UPDATE ON tickets
FOR EACH ROW EXECUTE FUNCTION fn_check_ticket_seat();

-- =====================================================================
-- БИЗНЕС-ФУНКЦИЯЛАР
-- =====================================================================

-- F1. Сеанстағы бос орындар (орындарды таңдау)
CREATE OR REPLACE FUNCTION get_free_seats(p_session_id INT)
RETURNS TABLE (seat_id INT, row_num INT, seat_num INT, seat_category VARCHAR) AS $$
    SELECT st.seat_id, st.row_num, st.seat_num, st.seat_category
    FROM sessions ss
    JOIN seats st ON st.hall_id = ss.hall_id
    WHERE ss.session_id = p_session_id
      AND NOT EXISTS (SELECT 1 FROM tickets t
                      WHERE t.session_id = ss.session_id AND t.seat_id = st.seat_id)
    ORDER BY st.row_num, st.seat_num;
$$ LANGUAGE sql;

-- F2. Брондау + билет сату + жеңілдік қолдану (бір транзакцияда)
--     p_seats  — орын id массиві, p_types — сәйкес билет түрлері
CREATE OR REPLACE FUNCTION book_tickets(
    p_customer_id INT, p_session_id INT, p_seats INT[], p_types INT[],
    p_discount_code VARCHAR DEFAULT NULL, p_employee_id INT DEFAULT NULL
) RETURNS INT AS $$
DECLARE
    v_booking_id INT; v_discount_id INT; v_pct NUMERIC := 0;
    v_base NUMERIC; v_start TIMESTAMP; v_gross NUMERIC := 0; i INT;
BEGIN
    IF array_length(p_seats,1) IS DISTINCT FROM array_length(p_types,1) THEN
        RAISE EXCEPTION 'Орындар мен билет түрлерінің саны тең болуы керек';
    END IF;
    SELECT base_price, start_time INTO v_base, v_start FROM sessions WHERE session_id = p_session_id;
    IF v_start IS NULL THEN RAISE EXCEPTION 'Сеанс % табылмады', p_session_id; END IF;

    IF p_discount_code IS NOT NULL THEN
        SELECT discount_id, discount_percent INTO v_discount_id, v_pct
        FROM discounts
        WHERE code = p_discount_code AND is_active
          AND v_start::date BETWEEN valid_from AND valid_to;
        IF v_discount_id IS NULL THEN
            RAISE EXCEPTION 'Промокод % жарамсыз', p_discount_code;
        END IF;
    END IF;

    INSERT INTO bookings (customer_id, session_id, employee_id, discount_id, status)
    VALUES (p_customer_id, p_session_id, p_employee_id, v_discount_id, 'pending')
    RETURNING booking_id INTO v_booking_id;

    FOR i IN 1 .. array_length(p_seats,1) LOOP
        INSERT INTO tickets (booking_id, session_id, seat_id, ticket_type_id, price)
        SELECT v_booking_id, p_session_id, p_seats[i], tt.ticket_type_id,
               ROUND(v_base * tt.price_multiplier)
        FROM ticket_types tt WHERE tt.ticket_type_id = p_types[i];
    END LOOP;   -- орын бос болмаса, uq_ticket_session_seat қате береді

    SELECT SUM(price) INTO v_gross FROM tickets WHERE booking_id = v_booking_id;
    UPDATE bookings SET total_amount = ROUND(v_gross * (1 - COALESCE(v_pct,0)/100), 2)
    WHERE booking_id = v_booking_id;
    RETURN v_booking_id;
END;
$$ LANGUAGE plpgsql;

-- F3. Төлем қабылдау (брондауды растау)
CREATE OR REPLACE FUNCTION pay_booking(p_booking_id INT, p_method VARCHAR)
RETURNS VOID AS $$
BEGIN
    INSERT INTO payments (booking_id, amount, payment_method, payment_time, status)
    SELECT booking_id, total_amount, p_method, CURRENT_TIMESTAMP, 'completed'
    FROM bookings WHERE booking_id = p_booking_id AND status = 'pending';
    IF NOT FOUND THEN RAISE EXCEPTION 'Брондау % pending күйінде емес', p_booking_id; END IF;
    UPDATE bookings SET status = 'confirmed' WHERE booking_id = p_booking_id;
END;
$$ LANGUAGE plpgsql;

-- F4. Брондауды болдырмау (орындар босатылады, төлем қайтарылады)
CREATE OR REPLACE FUNCTION cancel_booking(p_booking_id INT)
RETURNS VOID AS $$
BEGIN
    DELETE FROM tickets WHERE booking_id = p_booking_id;
    UPDATE payments SET status = 'refunded' WHERE booking_id = p_booking_id;
    UPDATE bookings SET status = 'cancelled' WHERE booking_id = p_booking_id;
END;
$$ LANGUAGE plpgsql;

-- =====================================================================
-- VIEW: сеанс бойынша толтырылу (аналитикада қолданылады)
-- =====================================================================
CREATE OR REPLACE VIEW v_session_occupancy AS
SELECT ss.session_id, ss.start_time, m.title, h.hall_id, h.name AS hall_name,
       c.name AS cinema_name, h.capacity,
       COUNT(t.ticket_id) AS sold_seats,
       ROUND(100.0 * COUNT(t.ticket_id) / h.capacity, 1) AS occupancy_pct
FROM sessions ss
JOIN movies  m ON m.movie_id  = ss.movie_id
JOIN halls   h ON h.hall_id   = ss.hall_id
JOIN cinemas c ON c.cinema_id = h.cinema_id
LEFT JOIN tickets t ON t.session_id = ss.session_id
GROUP BY ss.session_id, ss.start_time, m.title, h.hall_id, h.name, c.name, h.capacity;
