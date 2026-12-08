# 🎬 Cinema Ticket Booking System — Кинотеатр билетін сату

**Case 12** · Көп залды кинотеатрлар желісіне арналған реляциялық дерекқор және SQL-аналитика жобасы (PostgreSQL).

Жүйе сеанс кестесін құруды, орын таңдау мен брондауды, билет сатуды және жеңілдік қолдануды қамтиды. Аналитикалық бөлім фильмдердің кассалық жиынын, залдардың толтырылу пайызын және ең танымал сеанс уақыттарын есептейді.

![ERD](docs/erd.png)

## 📊 Негізгі нәтижелер (23–29 қараша 2026, 1 апта)

| Көрсеткіш | Мәні |
|---|---|
| Жалпы түсім | **10 427 424 ₸** |
| Сатылған билет (расталған) | **3 762** |
| Сеанс саны | 243 |
| Орташа толтырылу | **34.4 %** |
| №1 фильм | *Avatar: Fire and Ash* — 2.43 млн ₸ (23.3 %) |
| Ең танымал уақыт | **19:00** — орташа 53.2 % толы |
| Онлайн сатылым үлесі | 62.3 % |

Толығырақ: [results/analysis_summary.md](results/analysis_summary.md)

## 🗂 Жоба құрылымы

```
cinema-ticket-booking-analytics/
├── README.md
├── docs/
│   ├── project_brief.md            # жоба мақсаты, талаптар, бизнес-ережелер
│   ├── database_documentation.md   # әр кестенің сипаттамасы, байланыстар
│   ├── dbdiagram.dbml              # dbdiagram.io-ға арналған код
│   ├── erd.png                     # ER-диаграмма
│   └── final_report.pdf            # қорытынды есеп
├── database/
│   ├── 01_create_tables.sql        # 14 кесте
│   ├── 02_insert_data.sql          # тест деректері (~8 900 жол)
│   └── 03_constraints.sql          # FK, UNIQUE, CHECK, индекс, триггер, функция, VIEW
├── queries/
│   ├── 01_basic_queries.sql
│   ├── 02_filtering.sql
│   ├── 03_aggregation.sql
│   ├── 04_joins.sql
│   ├── 05_case_update_delete.sql   # + брондау/сату бизнес-сценарийі
│   └── 06_business_analysis.sql    # 3 аналитикалық есеп + терезе функциялары
├── results/
│   ├── query_results/              # әр файлдың нақты нәтижесі (.txt), CSV, графиктер
│   └── analysis_summary.md
└── presentation/
    └── final_presentation.pdf
```

## 🚀 Іске қосу

Талап: PostgreSQL 14+ (`psql`, pgAdmin немесе DBeaver).

```bash
createdb cinema
psql -d cinema -f database/01_create_tables.sql
psql -d cinema -f database/02_insert_data.sql
psql -d cinema -f database/03_constraints.sql

# сұраныстар
psql -d cinema -f queries/06_business_analysis.sql
```

> Реті маңызды: шектеулер деректер енгізілгеннен кейін қосылады, сондықтан 03-файл деректердің тұтастығын да тексереді.
> `05_case_update_delete.sql` барлық өзгерістерді `ROLLBACK`-пен қайтарады — оны бірнеше рет қауіпсіз іске қосуға болады.

## 🧩 Бизнес-функциялар

| Функция | Іске асуы |
|---|---|
| Сеанс кестесін құру | `INSERT INTO sessions` + `trg_session_overlap` триггері (бір залда сеанстар қиылыспайды) |
| Орындарды таңдау | `get_free_seats(session_id)` — бос орындар тізімі |
| Брондау + билет сату | `book_tickets(customer, session, seats[], types[], promo, employee)` |
| Жеңілдік қолдану | Промокод тексеріледі (белсенді ме, мерзімі) → `total_amount` есептеледі |
| Төлем / болдырмау | `pay_booking()`, `cancel_booking()` |
| Қос сатудан қорғаныс | `UNIQUE (session_id, seat_id)` |

```sql
-- Мысал: 2 ересек + 2 бала, FAMILY25 промокодымен
SELECT book_tickets(7, 120, ARRAY[1001,1002,1003,1004], ARRAY[1,1,3,3], 'FAMILY25');
```

## 🛠 Қолданылған SQL мүмкіндіктері

`SELECT` · `WHERE / BETWEEN / IN / LIKE / ILIKE` · `GROUP BY / HAVING` · `INNER / LEFT / SELF JOIN` · `CASE` · `FILTER` · `CTE (WITH)` · `RANK / ROW_NUMBER / LAG / SUM OVER` · `DISTINCT ON` · `STRING_AGG` · `VIEW` · `PL/pgSQL` функциялар мен триггерлер · транзакциялар, `SAVEPOINT`

## 📝 Ескерту

Деректер оқу мақсатында Python скриптімен генерацияланған (кездейсоқ, бірақ қайталанатын — `seed`). Клиент аттары, email және телефондар ойдан шығарылған.
