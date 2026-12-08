# Database Documentation — Cinema Ticket Booking System

ДҚБЖ: **PostgreSQL 14+** · Кесте саны: **14** · Сыртқы кілттер: **16** · Триггерлер: **2** · Функциялар: **4** · VIEW: **1**

![ERD](erd.png)

## 1. Кестелер және жол саны

| Кесте | Мақсаты | Жол саны |
|---|---|---|
| `cinemas` | Желідегі кинотеатрлар (филиалдар). | 3 |
| `halls` | Кинотеатр залдары. Әр зал бір кинотеатрға тиесілі. | 9 |
| `seats` | Залдағы физикалық орындар (қатар + орын нөмірі). | 426 |
| `movies` | Прокаттағы фильмдер. | 15 |
| `genres` | Жанрлар анықтамалығы. | 10 |
| `movie_genres` | Фильм мен жанр арасындағы көп-көпке (M:N) байланыс кестесі. | 37 |
| `employees` | Кинотеатр қызметкерлері (кассирлер брондау жасайды). | 12 |
| `sessions` | Сеанстар кестесі: қай фильм, қай залда, қашан, қандай бағамен. | 243 |
| `customers` | Клиенттер (тіркелген көрермендер). | 200 |
| `discounts` | Промокодтар мен акциялар. | 6 |
| `ticket_types` | Билет түрлері және базалық бағаға көбейткіш. | 4 |
| `bookings` | Брондау (тапсырыс). Бір брондауда бір сеансқа бірнеше билет болуы мүмкін. | 2021 |
| `tickets` | Сатылған билет — бір сеанстағы бір орын. | 3978 |
| `payments` | Брондау бойынша төлем. | 1927 |

## 2. Байланыстар (Relationships)

| Ата-кесте (1) | Бала-кесте (N) | Сыртқы кілт | ON DELETE |
|---|---|---|---|
| `cinemas` | `halls` | `cinema_id` | CASCADE |
| `cinemas` | `employees` | `cinema_id` | NO ACTION |
| `halls` | `seats` | `hall_id` | CASCADE |
| `halls` | `sessions` | `hall_id` | NO ACTION |
| `seats` | `tickets` | `seat_id` | NO ACTION |
| `movies` | `sessions` | `movie_id` | NO ACTION |
| `movies` | `movie_genres` | `movie_id` | CASCADE |
| `genres` | `movie_genres` | `genre_id` | CASCADE |
| `employees` | `bookings` | `employee_id` | SET NULL |
| `sessions` | `bookings` | `session_id` | NO ACTION |
| `sessions` | `tickets` | `session_id` | NO ACTION |
| `customers` | `bookings` | `customer_id` | NO ACTION |
| `discounts` | `bookings` | `discount_id` | SET NULL |
| `ticket_types` | `tickets` | `ticket_type_id` | NO ACTION |
| `bookings` | `tickets` | `booking_id` | CASCADE |
| `bookings` | `payments` | `booking_id` | CASCADE |

`payments.booking_id` UNIQUE болғандықтан, `bookings` ↔ `payments` байланысы **1:1**. `movies` ↔ `genres` байланысы `movie_genres` арқылы **M:N**.

## 3. Кестелердің толық сипаттамасы

### `cinemas`

Желідегі кинотеатрлар (филиалдар).

| Баған | Тип | Шектеу | Сипаттама |
|---|---|---|---|
| `cinema_id` | SERIAL | PK | Кинотеатр |
| `name` | VARCHAR(100) | NOT NULL, UNIQUE | Атауы |
| `city` | VARCHAR(50) | NOT NULL | Қала |
| `address` | VARCHAR(200) | NOT NULL | Мекенжай |
| `phone` | VARCHAR(20) |  | Телефон |
| `opened_date` | DATE |  | Ашылған күні |

### `halls`

Кинотеатр залдары. Әр зал бір кинотеатрға тиесілі.

| Баған | Тип | Шектеу | Сипаттама |
|---|---|---|---|
| `hall_id` | SERIAL | PK | Зал |
| `cinema_id` | INT | FK, NOT NULL | Кинотеатр |
| `name` | VARCHAR(50) | NOT NULL | Атауы |
| `hall_type` | VARCHAR(20) | NOT NULL | Standard / VIP / IMAX |
| `capacity` | INT | NOT NULL | Орын саны |

Қосымша шектеулер: `UNIQUE (cinema_id, name)`; `CHECK (((hall_type)::text = ANY ((ARRAY['Standard'::character varying, 'VIP'::character varying, 'IMAX'::character varying])::text[])))`; `CHECK ((capacity > 0))`

### `seats`

Залдағы физикалық орындар (қатар + орын нөмірі).

| Баған | Тип | Шектеу | Сипаттама |
|---|---|---|---|
| `seat_id` | SERIAL | PK | Орын |
| `hall_id` | INT | FK, NOT NULL | Зал |
| `row_num` | INT | NOT NULL | Қатар нөмірі |
| `seat_num` | INT | NOT NULL | Қатардағы орын нөмірі |
| `seat_category` | VARCHAR(20) | NOT NULL, DEFAULT 'standard' | standard / vip / sofa |

Қосымша шектеулер: `UNIQUE (hall_id, row_num, seat_num)`; `CHECK (((row_num > 0) AND (seat_num > 0)))`; `CHECK (((seat_category)::text = ANY ((ARRAY['standard'::character varying, 'vip'::character varying, 'sofa'::character varying])::text[])))`

### `movies`

Прокаттағы фильмдер.

| Баған | Тип | Шектеу | Сипаттама |
|---|---|---|---|
| `movie_id` | SERIAL | PK | Фильм |
| `title` | VARCHAR(150) | NOT NULL | Фильм атауы |
| `duration_min` | INT | NOT NULL | Ұзақтығы, минут |
| `age_rating` | VARCHAR(5) | NOT NULL | Жас шектеуі |
| `release_date` | DATE | NOT NULL | Прокатқа шыққан күні |
| `country` | VARCHAR(50) |  | Өндіруші ел |
| `language` | VARCHAR(30) |  | Көрсетілім тілі |
| `imdb_rating` | NUMERIC(3,1) |  | IMDb рейтингі |

Қосымша шектеулер: `CHECK (((duration_min >= 30) AND (duration_min <= 300)))`; `CHECK (((age_rating)::text = ANY ((ARRAY['0+'::character varying, '6+'::character varying, '12+'::character varying, '16+'::character varying, '18+'::character varying])::text[])))`; `CHECK (((imdb_rating >= (0)::numeric) AND (imdb_rating <= (10)::numeric)))`

### `genres`

Жанрлар анықтамалығы.

| Баған | Тип | Шектеу | Сипаттама |
|---|---|---|---|
| `genre_id` | SERIAL | PK | Жанр |
| `name` | VARCHAR(50) | NOT NULL, UNIQUE | Атауы |

### `movie_genres`

Фильм мен жанр арасындағы көп-көпке (M:N) байланыс кестесі.

| Баған | Тип | Шектеу | Сипаттама |
|---|---|---|---|
| `movie_id` | INT | PK, FK, NOT NULL | Фильм |
| `genre_id` | INT | PK, FK, NOT NULL | Жанр |

### `employees`

Кинотеатр қызметкерлері (кассирлер брондау жасайды).

| Баған | Тип | Шектеу | Сипаттама |
|---|---|---|---|
| `employee_id` | SERIAL | PK | Кассир (NULL = онлайн) |
| `cinema_id` | INT | FK, NOT NULL | Кинотеатр |
| `first_name` | VARCHAR(50) | NOT NULL | Аты |
| `last_name` | VARCHAR(50) | NOT NULL | Тегі |
| `position` | VARCHAR(50) | NOT NULL | Менеджер / Кассир / Администратор |
| `email` | VARCHAR(100) | NOT NULL, UNIQUE | Электронды пошта |
| `phone` | VARCHAR(20) |  | Телефон |
| `hire_date` | DATE | NOT NULL | Жұмысқа қабылданған күні |
| `salary` | NUMERIC(10,2) | NOT NULL | Жалақы, ₸ |

Қосымша шектеулер: `CHECK ((salary > (0)::numeric))`; `CHECK ((("position")::text = ANY ((ARRAY['Менеджер'::character varying, 'Кассир'::character varying, 'Администратор'::character varying])::text[])))`

### `sessions`

Сеанстар кестесі: қай фильм, қай залда, қашан, қандай бағамен.

| Баған | Тип | Шектеу | Сипаттама |
|---|---|---|---|
| `session_id` | SERIAL | PK | Сеанс |
| `movie_id` | INT | FK, NOT NULL | Фильм |
| `hall_id` | INT | FK, NOT NULL | Зал |
| `start_time` | TIMESTAMP | NOT NULL | Басталу уақыты |
| `end_time` | TIMESTAMP | NOT NULL | Аяқталу уақыты |
| `format` | VARCHAR(10) | NOT NULL, DEFAULT '2D' | 2D / 3D / IMAX |
| `base_price` | NUMERIC(10,2) | NOT NULL | Базалық баға (ересек), ₸ |

Қосымша шектеулер: `CHECK ((end_time > start_time))`; `CHECK ((base_price > (0)::numeric))`; `CHECK (((format)::text = ANY ((ARRAY['2D'::character varying, '3D'::character varying, 'IMAX'::character varying])::text[])))`

### `customers`

Клиенттер (тіркелген көрермендер).

| Баған | Тип | Шектеу | Сипаттама |
|---|---|---|---|
| `customer_id` | SERIAL | PK | Клиент |
| `first_name` | VARCHAR(50) | NOT NULL | Аты |
| `last_name` | VARCHAR(50) | NOT NULL | Тегі |
| `email` | VARCHAR(100) | NOT NULL, UNIQUE | Электронды пошта |
| `phone` | VARCHAR(20) |  | Телефон |
| `birth_date` | DATE |  | Туған күні |
| `registered_at` | TIMESTAMP | NOT NULL, DEFAULT CURRENT_TIMESTAMP | Тіркелген уақыты |

Қосымша шектеулер: `CHECK (((email)::text ~~ '%_@_%._%'::text))`

### `discounts`

Промокодтар мен акциялар.

| Баған | Тип | Шектеу | Сипаттама |
|---|---|---|---|
| `discount_id` | SERIAL | PK | Қолданылған промокод (NULL = жоқ) |
| `code` | VARCHAR(30) | NOT NULL, UNIQUE | Промокод |
| `description` | VARCHAR(200) |  | Сипаттама |
| `discount_percent` | NUMERIC(5,2) | NOT NULL | Жеңілдік, % |
| `valid_from` | DATE | NOT NULL | Басталу күні |
| `valid_to` | DATE | NOT NULL | Аяқталу күні |
| `is_active` | BOOLEAN | NOT NULL, DEFAULT TRUE | Белсенді ме |

Қосымша шектеулер: `CHECK (((discount_percent > (0)::numeric) AND (discount_percent <= (100)::numeric)))`; `CHECK ((valid_to >= valid_from))`

### `ticket_types`

Билет түрлері және базалық бағаға көбейткіш.

| Баған | Тип | Шектеу | Сипаттама |
|---|---|---|---|
| `ticket_type_id` | SERIAL | PK | Билет түрі |
| `name` | VARCHAR(30) | NOT NULL, UNIQUE | Атауы |
| `price_multiplier` | NUMERIC(4,2) | NOT NULL | Бағаға көбейткіш (1.00 = ересек) |

Қосымша шектеулер: `CHECK (((price_multiplier > (0)::numeric) AND (price_multiplier <= (2)::numeric)))`

### `bookings`

Брондау (тапсырыс). Бір брондауда бір сеансқа бірнеше билет болуы мүмкін.

| Баған | Тип | Шектеу | Сипаттама |
|---|---|---|---|
| `booking_id` | SERIAL | PK | Брондау |
| `customer_id` | INT | FK, NOT NULL | Клиент |
| `session_id` | INT | FK, NOT NULL | Сеанс |
| `employee_id` | INT | FK | Кассир (NULL = онлайн) |
| `discount_id` | INT | FK | Қолданылған промокод (NULL = жоқ) |
| `booking_time` | TIMESTAMP | NOT NULL, DEFAULT CURRENT_TIMESTAMP | Брондау уақыты |
| `status` | VARCHAR(20) | NOT NULL, DEFAULT 'pending' | Күйі |
| `total_amount` | NUMERIC(10,2) | NOT NULL, DEFAULT 0 | Жеңілдіктен кейінгі сома, ₸ |

Қосымша шектеулер: `CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying, 'cancelled'::character varying])::text[])))`; `CHECK ((total_amount >= (0)::numeric))`

### `tickets`

Сатылған билет — бір сеанстағы бір орын.

| Баған | Тип | Шектеу | Сипаттама |
|---|---|---|---|
| `ticket_id` | SERIAL | PK | Бірегей идентификатор |
| `booking_id` | INT | FK, NOT NULL | Брондау |
| `session_id` | INT | FK, NOT NULL | Сеанс |
| `seat_id` | INT | FK, NOT NULL | Орын |
| `ticket_type_id` | INT | FK, NOT NULL | Билет түрі |
| `price` | NUMERIC(10,2) | NOT NULL | Билет бағасы, ₸ |

Қосымша шектеулер: `UNIQUE (session_id, seat_id)`; `CHECK ((price >= (0)::numeric))`

### `payments`

Брондау бойынша төлем.

| Баған | Тип | Шектеу | Сипаттама |
|---|---|---|---|
| `payment_id` | SERIAL | PK | Бірегей идентификатор |
| `booking_id` | INT | FK, NOT NULL, UNIQUE | Брондау |
| `amount` | NUMERIC(10,2) | NOT NULL | Төлем сомасы, ₸ |
| `payment_method` | VARCHAR(20) | NOT NULL | card / cash / kaspi |
| `payment_time` | TIMESTAMP | NOT NULL | Төлем уақыты |
| `status` | VARCHAR(20) | NOT NULL | Күйі |

Қосымша шектеулер: `CHECK ((amount >= (0)::numeric))`; `CHECK (((payment_method)::text = ANY ((ARRAY['card'::character varying, 'cash'::character varying, 'kaspi'::character varying])::text[])))`; `CHECK (((status)::text = ANY ((ARRAY['completed'::character varying, 'refunded'::character varying])::text[])))`

## 4. Триггерлер

| Триггер | Кесте | Не тексереді |
|---|---|---|
| `trg_session_overlap` | sessions | Бір залда сеанстардың уақыты қиылыспауы |
| `trg_ticket_seat` | tickets | Орын сеанс залына тиесілі және билет сеансы брондау сеансымен бірдей |

## 5. Функциялар

| Функция | Қайтарады | Мақсаты |
|---|---|---|
| `get_free_seats(session_id)` | TABLE | Сеанстағы бос орындар (орын таңдау) |
| `book_tickets(customer, session, seats[], types[], promo, employee)` | booking_id | Брондау + билеттер + жеңілдік бір транзакцияда |
| `pay_booking(booking_id, method)` | VOID | Төлем жазу, күйді `confirmed`-ке ауыстыру |
| `cancel_booking(booking_id)` | VOID | Билеттерді өшіру, төлемді `refunded` ету |

## 6. VIEW

`v_session_occupancy` — әр сеанс бойынша сатылған орын саны және толтырылу пайызы. Аналитикалық сұраныстардың негізі.

## 7. Индекстер

`sessions(start_time)`, `sessions(movie_id)`, `sessions(hall_id)`, `bookings(session_id)`, `bookings(customer_id)`, `tickets(booking_id)`, `seats(hall_id)` — жиі JOIN және WHERE жасалатын бағандар.

## 8. Нормализация

Схема **3NF** талаптарына сай: әр кестеде атомарлы мәндер (1NF), құрама кілті бар `movie_genres`-те ішінара тәуелділік жоқ (2NF), транзитивті тәуелділіктер бөлек анықтамалықтарға шығарылған — жанрлар, билет түрлері, жеңілдіктер (3NF).

Саналы денормализация: `tickets.session_id` (`bookings` арқылы да алуға болады) — `UNIQUE(session_id, seat_id)` шектеуін қою үшін сақталған, сәйкестігін `trg_ticket_seat` тексереді. `tickets.price` және `bookings.total_amount` — сату сәтіндегі бағаны тарихи түрде бекіту үшін (кейін base_price өзгерсе де түсім өзгермейді).
