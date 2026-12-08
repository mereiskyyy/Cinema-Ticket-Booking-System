-- =====================================================================
-- CINEMA TICKET BOOKING SYSTEM (Кинотеатр билетін сату)
-- 01_create_tables.sql — кестелерді құру (PostgreSQL 14+)
-- Мұнда тек бағандар, деректер типтері, PRIMARY KEY және NOT NULL.
-- FOREIGN KEY, CHECK, UNIQUE, индекстер және триггерлер → 03_constraints.sql
-- Іске қосу реті: 01_create_tables → 02_insert_data → 03_constraints
-- =====================================================================

DROP TABLE IF EXISTS payments, tickets, bookings, sessions, movie_genres,
    seats, halls, employees, movies, genres, customers, discounts,
    ticket_types, cinemas CASCADE;

-- 1. Кинотеатрлар (желідегі филиалдар)
CREATE TABLE cinemas (
    cinema_id     SERIAL PRIMARY KEY,
    name          VARCHAR(100) NOT NULL,
    city          VARCHAR(50)  NOT NULL,
    address       VARCHAR(200) NOT NULL,
    phone         VARCHAR(20),
    opened_date   DATE
);

-- 2. Залдар
CREATE TABLE halls (
    hall_id       SERIAL PRIMARY KEY,
    cinema_id     INT          NOT NULL,
    name          VARCHAR(50)  NOT NULL,
    hall_type     VARCHAR(20)  NOT NULL,      -- Standard / VIP / IMAX
    capacity      INT          NOT NULL
);

-- 3. Орындар
CREATE TABLE seats (
    seat_id       SERIAL PRIMARY KEY,
    hall_id       INT          NOT NULL,
    row_num       INT          NOT NULL,
    seat_num      INT          NOT NULL,
    seat_category VARCHAR(20)  NOT NULL DEFAULT 'standard'  -- standard / vip / sofa
);

-- 4. Фильмдер
CREATE TABLE movies (
    movie_id      SERIAL PRIMARY KEY,
    title         VARCHAR(150) NOT NULL,
    duration_min  INT          NOT NULL,
    age_rating    VARCHAR(5)   NOT NULL,      -- 0+, 6+, 12+, 16+, 18+
    release_date  DATE         NOT NULL,
    country       VARCHAR(50),
    language      VARCHAR(30),
    imdb_rating   NUMERIC(3,1)
);

-- 5. Жанрлар
CREATE TABLE genres (
    genre_id      SERIAL PRIMARY KEY,
    name          VARCHAR(50)  NOT NULL
);

-- 6. Фильм ↔ Жанр (көп-көпке байланыс)
CREATE TABLE movie_genres (
    movie_id      INT NOT NULL,
    genre_id      INT NOT NULL,
    PRIMARY KEY (movie_id, genre_id)
);

-- 7. Қызметкерлер
CREATE TABLE employees (
    employee_id   SERIAL PRIMARY KEY,
    cinema_id     INT          NOT NULL,
    first_name    VARCHAR(50)  NOT NULL,
    last_name     VARCHAR(50)  NOT NULL,
    position      VARCHAR(50)  NOT NULL,      -- Менеджер / Кассир / Администратор
    email         VARCHAR(100) NOT NULL,
    phone         VARCHAR(20),
    hire_date     DATE         NOT NULL,
    salary        NUMERIC(10,2) NOT NULL
);

-- 8. Сеанстар
CREATE TABLE sessions (
    session_id    SERIAL PRIMARY KEY,
    movie_id      INT          NOT NULL,
    hall_id       INT          NOT NULL,
    start_time    TIMESTAMP    NOT NULL,
    end_time      TIMESTAMP    NOT NULL,
    format        VARCHAR(10)  NOT NULL DEFAULT '2D',  -- 2D / 3D / IMAX
    base_price    NUMERIC(10,2) NOT NULL
);

-- 9. Клиенттер
CREATE TABLE customers (
    customer_id   SERIAL PRIMARY KEY,
    first_name    VARCHAR(50)  NOT NULL,
    last_name     VARCHAR(50)  NOT NULL,
    email         VARCHAR(100) NOT NULL,
    phone         VARCHAR(20),
    birth_date    DATE,
    registered_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 10. Жеңілдіктер (промо-акциялар)
CREATE TABLE discounts (
    discount_id      SERIAL PRIMARY KEY,
    code             VARCHAR(30)  NOT NULL,
    description      VARCHAR(200),
    discount_percent NUMERIC(5,2) NOT NULL,
    valid_from       DATE         NOT NULL,
    valid_to         DATE         NOT NULL,
    is_active        BOOLEAN      NOT NULL DEFAULT TRUE
);

-- 11. Билет түрлері
CREATE TABLE ticket_types (
    ticket_type_id   SERIAL PRIMARY KEY,
    name             VARCHAR(30)  NOT NULL,   -- Ересек / Студент / Бала / Зейнеткер
    price_multiplier NUMERIC(4,2) NOT NULL    -- base_price-ке көбейткіш
);

-- 12. Брондаулар (бір тапсырыс = бірнеше билет)
CREATE TABLE bookings (
    booking_id    SERIAL PRIMARY KEY,
    customer_id   INT          NOT NULL,
    session_id    INT          NOT NULL,
    employee_id   INT,                        -- NULL = онлайн брондау
    discount_id   INT,                        -- NULL = жеңілдіксіз
    booking_time  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status        VARCHAR(20)  NOT NULL DEFAULT 'pending', -- pending / confirmed / cancelled
    total_amount  NUMERIC(10,2) NOT NULL DEFAULT 0
);

-- 13. Билеттер (бір орын = бір билет)
CREATE TABLE tickets (
    ticket_id      SERIAL PRIMARY KEY,
    booking_id     INT          NOT NULL,
    session_id     INT          NOT NULL,
    seat_id        INT          NOT NULL,
    ticket_type_id INT          NOT NULL,
    price          NUMERIC(10,2) NOT NULL
);

-- 14. Төлемдер
CREATE TABLE payments (
    payment_id     SERIAL PRIMARY KEY,
    booking_id     INT          NOT NULL,
    amount         NUMERIC(10,2) NOT NULL,
    payment_method VARCHAR(20)  NOT NULL,     -- card / cash / kaspi
    payment_time   TIMESTAMP    NOT NULL,
    status         VARCHAR(20)  NOT NULL      -- completed / refunded
);
