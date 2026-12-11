# Akoma Fitness Studio: Data and Business Questions

A PostgreSQL database for Akoma Fitness Studio, the SQL that answers its business
questions, and a Java data-access layer over JDBC.

## What is in the repository

- `MODEL.md`: the data model and the reasoning behind each table.
- `sql/schema/01_schema.sql`: the `akoma` schema, its constraints and the capacity trigger.
- `sql/seed/02_seed.sql`: the rows of the three CSV exports, cleaned and loaded into the schema.
- `sql/queries/`: one query per business question.
- `java/`: create, read, update and delete for plans and members over JDBC, with a runnable
  demo.
- The [design rationale](#design-rationale) below: the modelling decisions, how the schema records
  who changed a price or a booking, and where the member notes belong.
- `AMBIGUITY.md` and the [ambiguity log](#ambiguity-log) below: each gap in the brief and the
  decision taken.

You need Docker to run the database. The Java layer also needs Java 21 and Maven.

## What was initially given

- `data/class_bookings.csv`, `data/plans.csv`, `data/plan_changes.csv`: today's records.
- `BUSINESS_QUESTIONS.md`: the questions your database and SQL must answer, and the
  rule it must enforce. Your schema and queries are checked against it.

The files were exports from how the business kept its records. They were messy on
purpose, and reading them before designing anything showed what went wrong when the
data lived this way.

## Ambiguity log

Ambiguities found in the gym booking data and the decisions taken to resolve them.

| # | Ambiguity | Evidence | Decision | Rationale |
|---|---|---|---|---|
| 1 | Can different trainers teach the same class type? | Each class type always has the same trainer in the data. | Allow it so cover trainers can be recorded. Put `trainer_id` on `class_session`. | Who taught a session is a fact about that session, and putting it there costs nothing even if every type keeps one trainer. |
| 2 | Can capacity differ between sessions of the same type? | The data shows a fixed capacity for each type. | Allow it. Store `class_capacity` on `class_session`. | Capacity depends on the room and the day, and the overbooking rule is checked against each session. |
| 3 | Is booking 95 a duplicate? | Same member, class and time as booking 6. Only the email's capital letters differ. | Treat it as a duplicate. Store emails in lowercase. Make (member, session) unique. Booking 95 is not loaded and is listed in `scratch.rejected_booking`. | One member cannot take one place twice. Lowercase emails stop the same mismatch coming back. |
| 4 | Is overbooking allowed? | Strength, 7 Feb 12:00: 9 bookings (86 to 94) for 8 places. | Refuse it (see row 16). Booking 94 (Esi Quaye), the 9th, is not loaded and is listed in `scratch.rejected_booking`. | The brief says the database must refuse a booking past capacity. With no booking time in the source, booking ID order is the only guess at who booked last. The side table keeps a record of the rejection. |
| 5 | Is `current_plan` the plan now or at booking time? | Kwame changed to MONTHLY on 10 Feb, but earlier bookings already say MONTHLY. | Treat `member.current_plan` as the plan now. Store the plan at booking time as a snapshot in `class_booking.plan_id`. The seed fills it from `plan_changes` by class date. | A disputed charge should read the plan recorded when the booking was made, not one recomputed later. |
| 6 | What plan did a member start on? | Members with no plan changes have no history. | Use the `old_plan` of the member's next plan change. With no change on record, use `current_plan`. | A change log row says what the member was on before it. A member with no change has always been on their current plan. |
| 7 | What time did a plan change happen? | `changed_on` has a date but no time. Kwame had a class at 12:00 on 10 Feb, the day he changed. | Keep `changed_on` as a date. A change takes effect from the start of that day, so Kwame's 10 Feb Yoga counts as MONTHLY. | The source has no time to load, and a made-up time would look real. A member normally changes plan before booking under it, so that same-day booking is billed on the new plan. |
| 8 | Who is "Owner", and is "Esi" a member? | `changed_by` text; a member named Esi Quaye also exists | Model staff as employees, separate from members. "Front desk (Esi)" becomes employee Esi in role Front desk. "Owner" becomes employee "Owner (name not recorded)" in role Owner. | Nothing links the front-desk Esi to member Esi Quaye, so merging them would be a guess. Keeping the unknown owner as an employee row lets `changed_by` stay a foreign key. |
| 9 | Is email a reliable member identifier? | `plan_changes` links to members by email | Use `member_id`. Keep email unique. | An email can change. A surrogate key keeps every foreign key stable, and the unique email still serves as the lookup key for the source files. |
| 10 | Is a booking the same as attending? | No attendance data | Treat a booking as a booking only. Add an `attended` flag if attendance is needed. | The data cannot support attendance claims, and no business question asks about attendance. |
| 11 | What does "last 30 days" or "last month" mean? | The data ends in Feb 2025. | Use the brief's reference date, 28 Feb 2025. "Last month" is February 2025. | The brief fixes today as 2025-02-28, so the answers do not depend on when the query runs. |
| 12 | Do empty sessions and members who never booked exist? | The source only contains booked rows. | The design supports them. The seed adds one of each as a labelled test fixture: an unbooked HIIT session on 27 Feb 18:00 and a member who never booked (Kwesi Ofori). | Sessions and members are separate tables, so they can exist without bookings. Without the fixtures, a query that drops them (an INNER JOIN, or `count(*)` on a LEFT JOIN) would look correct on this data. |
| 13 | How are class packs used up? | CLASS_PACK is "per 10 classes", with no counter or expiry. | Out of scope. | No business question needs a pack balance, and it can be derived later from bookings made on CLASS_PACK. |
| 14 | What time zone are the times in? | `class_datetime` has no zone. | Assume local Ghana time (`Africa/Accra`). Store `timestamptz`. | Ghana uses GMT all year with no daylight saving, so the assumption cannot shift any times. |
| 15 | Should health notes be protected? | Notes on injuries, asthma and pregnancy | Store them once on `member`. The seed drops its raw scratch rows after loading, so no second copy is left. Access is restricted with column GRANTs when the database roles are set up, which is outside this schema. | Repeating them on every booking spreads sensitive data. One copy is easier to restrict. |
| 16 | How does the database refuse an overbooking? | The brief says it cannot be left to the application. | A BEFORE INSERT OR UPDATE trigger on `class_booking` writes to the session row (a no-op `UPDATE`), counts the session's bookings, and raises an error if the new row would exceed `class_capacity`. | A CHECK cannot see other rows. The write makes concurrent bookings for one session queue, and under REPEATABLE READ the later one fails, so two bookings cannot both take the last place. `SELECT ... FOR UPDATE` would not stop that under REPEATABLE READ. |
| 17 | When was each booking made? | The bookings export has no booking time. | Load `booked_at` as NULL for historical rows. New bookings default to `now()`. | A made-up booking time would look like real evidence in a dispute. NULL marks it honestly as unknown. |
| 18 | Can a plan's price or billing change, and what applied before? | `plans.csv` holds only today's prices, and question 4 is a disputed charge. | Add `plan_history`: one row per plan version, holding the name, price and billing in force from `changed_on`, with `changed_by`. The seed loads no rows, because `plans.csv` gives no date the prices started. | Overwriting `plan` would lose the price that applied on a booking's date. A made-up start date would look real, so the history starts with the first recorded change. |
| 19 | Can a staff member's role change, and in what role did they record a change? | `changed_by` reads "Front desk (Esi)", so the role at that time is part of the audit fact. | Add `employee_history`: one row per role assignment, with `changed_on` and `changed_by`. The seed loads one row per employee, dated their first recorded plan change (Esi 25 Jan, Owner 14 Feb), with `changed_by` NULL. | The files give no date a role started, but they show each person acting in that role by their first change, so that date is evidence, not a guess. If Esi is promoted later, her 10 Feb plan change still shows she made it as front desk. |
| 20 | Can the same record change twice in one day? | `changed_on` in `plan_changes` is a date with no time. | Allow at most one change per day: `UNIQUE (…, changed_on)` on `member_plan_changes`, `plan_history` and `employee_history`. | Two changes on the same day could not be put in order, so "which plan was a member on, on date D" would have two answers. |
| 21 | Can a trainer run two sessions at the same time? | The data never shows it. | Refuse it: `UNIQUE (trainer_id, class_datetime)` on `class_session`. | One person cannot teach two rooms at once. |

## Setting up PostgreSQL

The lab uses **PostgreSQL**. The quickest setup is Docker:

```bash
docker run --name labdb -e POSTGRES_PASSWORD=<your-password> -p 5432:5432 -d postgres:17
```

Replace `<your-password>` with a password of your own. Then you can connect with any client
(psql, IntelliJ's database tool, DBeaver) to `localhost:5432` as user `postgres` with that
password. The next step loads the data, so there is no need to import the CSV files by hand.

## Building the database

With the container from the step above running, from the repository root:

```bash
docker exec -i labdb psql -U postgres -v ON_ERROR_STOP=1 < sql/schema/01_schema.sql
docker exec -i labdb psql -U postgres -v ON_ERROR_STOP=1 < sql/seed/02_seed.sql
```

The schema creates the `akoma` schema; running it again drops and rebuilds it.
The seed empties the `akoma` tables before loading, so it is safe to run again.
Rows the seed refused are listed in `scratch.rejected_booking`.

## Running the queries

Each file in `sql/queries/` answers one question in `BUSINESS_QUESTIONS.md`. Run one
the same way, for example:

```bash
docker exec -i labdb psql -U postgres -v ON_ERROR_STOP=1 < sql/queries/q1_class_fill_february.sql
```

## Java data access

`java/` is a Maven project (Java 21) with a JDBC data-access layer for plans and members.

| Class | Package | What it does |
|---|---|---|
| `PlanRepository`, `MemberRepository` | `plan`, `member` | Interfaces for create, read (by id and all), update and delete. |
| `JdbcPlanRepository`, `JdbcMemberRepository` | `plan`, `member` | JDBC implementations. Every value is bound as a `?` parameter. |
| `JdbcStatements` | `persistence` | Runs each statement and closes the connection, statement and result set with try-with-resources. Stops any statement that runs longer than 5 seconds. |
| `DataAccessException` | `persistence` | Thrown when a statement fails. Names the operation and keeps the PostgreSQL error as its cause. |
| `DatabaseConfig` | `persistence` | Reads the connection settings and hides the password in `toString`. |
| `AkomaDemo` | `com.amalitech.akoma` | The walkthrough: create, read, list, update, a refused delete, then clean-up. |
| `Main` | `com.amalitech.akoma` | Reads `.env` and runs `AkomaDemo`. |

| Task | Command (from the repository root) | Notes |
|---|---|---|
| Run the tests | `mvn -f java/pom.xml verify` | Needs Docker. The tests start their own PostgreSQL 17 container and rebuild the schema before each test. |
| Set up the connection | `cp .env.example .env` | Then set `AKOMA_DB_PASSWORD` to the password you chose for the container. `.env` is not committed. |
| Run the demo | `mvn -f java/pom.xml -q compile exec:java` | Runs against the database built above, and deletes everything it creates so it can run again. |

| Setting | Meaning | Example value |
|---|---|---|
| `AKOMA_DB_URL` | JDBC URL of the database | `jdbc:postgresql://localhost:5432/postgres` |
| `AKOMA_DB_USER` | Database user | `postgres` |
| `AKOMA_DB_PASSWORD` | Database password | the one you chose |

Environment variables with these names override the values in `.env`.

`update` replaces the row only. It does not add a `plan_history` or `member_plan_changes` row,
because those rows need the employee who made the change and the CRUD methods do not take one.

The Java code uses 4-space indentation.

## Design rationale

### Modelling and normalization

| Decision | Why |
|---|---|
| Split the bookings export into `member`, `class_type`, `class_session`, `trainer` and `plan`. `class_booking` holds only keys (third normal form). | The export repeated the member, the class and the notes on every row. A fact stored many times can be changed in one row and missed in the others, so a member's email or a trainer's name now lives in exactly one place. |
| Use generated integer keys, not emails or names. | An email or a name can change. A generated key never does, so no foreign key has to be updated when someone's details change. Emails stay unique so they still identify a member. |
| Separate a class type from a session, and put trainer and capacity on the session. | A cover trainer or a smaller room applies to one session, not to every Yoga class. The capacity rule is checked per session, so capacity has to live there. |
| Store the plan on each booking (`class_booking.plan_id`) as well as on the member. | `member.current_plan` only says what the plan is now. A disputed charge needs the plan in force when the booking was made, and recomputing it later could give a different answer. |
| Keep plan prices and plan changes as history rows (`plan_history`, `member_plan_changes`). | Overwriting a price loses what a member was charged before. A row per change answers "which plan, at what price, on this date" for any date. |
| Model staff as `employee` rows with a `role`, separate from members. | The source wrote "Front desk (Esi)" and "Owner" as free text. As rows, every "changed by" is a foreign key that has to point at a real person, and a role change does not rewrite past records. |
| Enforce the rules in the database: one booking per member per session, a trigger that refuses overbooking, and `ON DELETE RESTRICT` on every foreign key. | The brief says overbooking cannot be left to the application. Rules in the schema hold for every client, including the Java layer and psql, and audit rows can never be deleted from under a booking. |

### Recording who changed a price or a booking, and when

Price changes need no schema change. A price change inserts a `plan_history` row with
`changed_by` and `changed_on`, and updates `plan`.

Booking changes need one new table. No existing table is altered, rebuilt or reloaded:

```sql
CREATE TABLE akoma.class_booking_history (
    booking_history_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    booking_id         integer     NOT NULL REFERENCES akoma.class_booking ON DELETE RESTRICT,
    old_session_id     integer     REFERENCES akoma.class_session ON DELETE RESTRICT,
    new_session_id     integer     REFERENCES akoma.class_session ON DELETE RESTRICT,
    changed_at         timestamptz NOT NULL DEFAULT now(),
    changed_by         integer     NOT NULL REFERENCES akoma.employee ON DELETE RESTRICT
);
```

This works because the design already points every change at an `employee` and keeps history as
rows, not columns, the same pattern as `member_plan_changes` and `plan_history`. `changed_at` is a
timestamp rather than a date because a booking can be moved twice in one day.

### Where the free-form notes belong

Keep them in PostgreSQL, in the `member_notes` column. Six of the eleven members have a note, one
short line each, and three of those notes are health information (an injury, asthma, a pregnancy).

- A note belongs to one member and is read with that member. A column needs no join and no second
  system to keep in sync.
- Health information needs access control. One column can be restricted with a column `GRANT`, and
  it shares the backups and transactions of the rest of the member record. A document store would
  be a second place to secure.
- A document store pays off when records are large, vary in shape, or need full-text search at
  scale. None of that is true here. If notes later gain structure, such as tags or dated entries, a
  `jsonb` column or a `member_note` table in the same database handles it before a new store would.
