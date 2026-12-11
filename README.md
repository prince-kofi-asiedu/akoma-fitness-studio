# Akoma Fitness Studio

## What this project is

Akoma Fitness Studio is a small gym. It has members, trainers, classes (Yoga, Pilates, Strength
and so on), membership plans, and bookings, where a member books a place in a class.

This project has three parts:

- A **database** (PostgreSQL) that stores all of that in tidy tables.
- **SQL queries** that answer the five questions the owner asked, such as "How full was each
  class last month?"
- A small **Java program** that can add, read, change and delete plans and members in the
  database.

To run it you need Docker. To run the Java part you also need Java 21 and Maven.

## What's in the folder

- `MODEL.md`: diagrams of the tables and how they connect.
- `sql/schema/01_schema.sql`: builds the empty tables and the rules they must follow.
- `sql/seed/02_seed.sql`: cleans the original spreadsheet data and loads it into the tables.
- `sql/queries/`: one file per business question.
- `sql/schema/03_pseudonymised_analytics.sql` and `sql/analytics/`: the extra feature we added
  (see [the last section](#one-improvement-beyond-the-brief)).
- `java/`: the Java program and its tests.
- `AMBIGUITY.md`: every unclear point in the brief and what we decided.
- `BUSINESS_QUESTIONS.md`: the owner's questions and the one rule the database must enforce.
- `data/`: the three original spreadsheets.

## What we started with

We got three spreadsheet files (CSV files): the bookings, the plans and their prices, and a log
of members changing plans. They were messy on purpose. The same member's details were copied onto
every booking, one class was overbooked, and one booking was entered twice. Reading the mess
first showed us what the database had to fix.

We also got a list of questions the database must answer, and one rule: **a class can never be
booked past its capacity**, and the database itself must refuse it.

## Ambiguity Log

The brief and the data left some things unclear. Here is each one, what we decided and why. The
numbers match the full log, with its evidence column, in [AMBIGUITY.md](AMBIGUITY.md).

**Classes and trainers**

- **1. Can two trainers teach the same kind of class?** Yes. The trainer is saved on each
  session, so a cover trainer can be recorded.
- **2. Can two sessions of the same class have different capacities?** Yes. Capacity is saved
  on each session, because a room or a day can change it.
- **21. Can a trainer teach two sessions at the same time?** No. The database refuses it,
  because one person can't be in two rooms.

**Bookings**

- **3. Is booking 95 a copy of booking 6?** Yes. They're the same member, class and time, and
  only the email's capital letters differ. We keep one, store every email in lowercase, and
  allow one booking per member per session. Booking 95 is kept aside in a "rejected" list.
- **4. Is overbooking allowed?** No. One Strength class had 9 bookings for 8 places. The 9th
  booking (94, Esi Quaye) is refused and kept in the rejected list. The data has no booking
  times, so the highest booking number is our best guess at who booked last.
- **10. Does a booking mean the member came?** No. We only know they booked. Attendance could be
  added later if needed.
- **16. How does the database refuse an overbooking?** Before saving a booking, a small program
  inside the database (a trigger) counts the bookings for that session. If the class is full,
  it refuses. It also makes two people booking the last place at the same moment take turns, so
  only one of them gets it.
- **17. When was each booking made?** The old data doesn't say, so those bookings have no
  booking time. We didn't invent one, because a made-up time could look like evidence in a
  dispute. New bookings get the current time automatically.

**Plans and prices**

- **5. Is a member's plan "now" or "when they booked"?** Both are kept. The member has a current
  plan, and each booking saves the plan the member was on that day. That matters when someone
  disputes a charge.
- **6. What plan did a member start on?** If they changed plan, it's the plan they changed from.
  If they never changed, it's their current plan.
- **7. What time did a plan change happen?** The log only has a date. We treat a change as
  starting at the beginning of that day.
- **13. How are class packs used up?** Out of scope. No question needs it, and it could be
  worked out later from the bookings.
- **18. Can a plan's price change?** Yes. A history table keeps every past price, so we can tell
  what a plan cost on any date. It starts empty, because the data doesn't say when today's
  prices began.
- **20. Can something change twice in one day?** No, at most once per day. The log only has
  dates, so two same-day changes couldn't be put in order.

**People and staff**

- **8. Who are "Owner" and "Front desk (Esi)"?** They're staff, stored apart from members.
  Nothing proves front-desk Esi is the member Esi Quaye, so we don't merge them.
- **9. Is email a good way to identify a member?** Not on its own, because emails change. Each
  member gets a number (an id) that never changes. Emails still have to be unique.
- **19. Can a staff member's role change?** Yes. A history table records each role, so old
  changes still show the role the person had at the time.

**Dates and times**

- **11. What do "last 30 days" and "last month" mean?** The brief says today is 28 Feb 2025, so
  "last month" is February 2025.
- **14. What time zone are the times in?** Ghana time. Ghana stays on GMT all year, so nothing
  shifts.

**Test examples**

- **12. Can a class have no bookings, or a member never book?** Yes. We added one of each, an
  empty HIIT session on 27 Feb at 18:00 and a member who never booked (Kwesi Ofori), so the
  queries are tested on them.

**Private health notes**

- **15. Should health notes be protected?** Yes. Notes about an injury, asthma and a pregnancy
  are stored once, on the member, not copied onto every booking. The analyst account added in
  the last section can't read them.

## Getting it running

1. Start a PostgreSQL database in Docker. Pick your own password:

   ```bash
   docker run --name labdb -e POSTGRES_PASSWORD=<your-password> -p 5432:5432 -d postgres:17
   ```

2. Build the tables, load the data, and switch on the extra feature. Run these from the project
   folder:

   ```bash
   docker exec -i labdb psql -U postgres -v ON_ERROR_STOP=1 < sql/schema/01_schema.sql
   docker exec -i labdb psql -U postgres -v ON_ERROR_STOP=1 < sql/seed/02_seed.sql
   docker exec -i labdb psql -U postgres -v ON_ERROR_STOP=1 < sql/schema/03_pseudonymised_analytics.sql
   ```

   All three are safe to run again. Running the first one again wipes and rebuilds the tables,
   so run the other two after it.

3. Answer a question. Each file in `sql/queries/` answers one question, for example:

   ```bash
   docker exec -i labdb psql -U postgres -v ON_ERROR_STOP=1 < sql/queries/q1_class_fill_february.sql
   ```

## The Java part

The `java/` folder holds a small program that adds, reads, changes and deletes plans and members.

| Piece | What it does |
|---|---|
| `PlanRepository`, `MemberRepository` | The list of things you can do with plans and members. |
| `JdbcPlanRepository`, `JdbcMemberRepository` | Do those things in the database. Values are always sent separately from the SQL, which keeps it safe. |
| `JdbcStatements` | Runs each SQL statement, always closes the connection afterwards, and stops anything that takes longer than 5 seconds. |
| `DataAccessException` | The error you get when something fails. It says what was being done. |
| `DatabaseConfig` | Reads the connection settings and hides the password when printed. |
| `AkomaDemo` | A walkthrough: add, read, list, change, a delete the database refuses, then tidy up. |
| `Main` | Starts the demo. |

How to use it (from the project folder):

- **Run the tests:** `mvn -f java/pom.xml verify`. The tests start their own database in Docker.
- **Set up the connection:** `cp .env.example .env`, then put your database password in
  `AKOMA_DB_PASSWORD`.
- **Run the demo:** `mvn -f java/pom.xml -q compile exec:java`. It deletes everything it creates,
  so you can run it again.

The three settings are `AKOMA_DB_URL` (where the database is), `AKOMA_DB_USER` and
`AKOMA_DB_PASSWORD`.

One thing to know: changing a plan or member through Java changes the row only. It doesn't
record who made the change, because the Java methods aren't told who that is.

## Design Rationale

**The tables.** The bookings spreadsheet was split into these tables, each holding one kind of
thing:

| Table | Holds | Example |
|---|---|---|
| `member` | One row per member: name, email, phone, current plan, notes | Kwame Owusu |
| `trainer` | One row per trainer | the Yoga trainer |
| `class_type` | One row per kind of class | Yoga, Pilates, Strength |
| `class_session` | One row per scheduled class: type, date and time, trainer, capacity | Strength, 7 Feb, 12:00, 8 places |
| `class_booking` | One row per booking: which member, which session, which plan | Kwame in Yoga on 10 Feb, on MONTHLY |
| `plan` | One row per plan, with its price and billing | MONTHLY |
| `member_plan_changes` | One row each time a member changes plan, with who made the change | Kwame, PAY_AS_YOU_GO to MONTHLY, 10 Feb |
| `plan_history` | One row each time a plan's price or billing changes | (empty for now) |
| `employee`, `role`, `employee_history` | Staff, their job titles, and when a job title changed | Esi, Front desk |

**The decisions behind them:**

- **Each fact is stored once.** The spreadsheet copied a member's name, email, phone and notes
  onto every one of their bookings. Copies drift apart: bookings 6 and 95 were the same booking,
  with the email typed in different capital letters. Now the email lives only on the `member`
  row, and a booking just points to that row.
- **Rows are linked by id numbers, not by emails or names.** Every table gives each row a number
  that never changes, such as `member_id`. The plan-change log linked members by email, but an
  email can change. If a member changes their email now, only one row changes and every booking
  still points to the right person.
- **A class type is separate from a session.** "Yoga" is a class type. "Yoga on 10 Feb at 12:00"
  is a session. The trainer and the number of places are stored on the session, so a cover
  trainer or a smaller room can apply to one session without changing every Yoga class. The
  overbooking rule counts places per session, so capacity has to live there.
- **Each booking saves the plan the member was on.** Kwame's current plan is MONTHLY, but he was
  on PAY_AS_YOU_GO before 10 Feb. If he disputes a charge from before 10 Feb, the booking itself shows
  which plan applied. The answer doesn't depend on working it out again later.
- **History is added, never overwritten.** When a member changes plan, a new row goes into
  `member_plan_changes` and the old rows stay. When a price changes, a new row goes into
  `plan_history`. That's how question 5 ("which plan was Yaa on, on 1 Feb?") can be answered for
  any date.
- **Staff are stored apart from members.** The spreadsheet wrote "Front desk (Esi)" and "Owner"
  as plain text. Now each is an `employee` row, and every change points to one, so a change can't
  name someone who doesn't exist. A member named Esi Quaye also exists, but nothing shows she's
  the same person as front-desk Esi, so they stay separate.
- **The database enforces the rules itself.** A member can book a session only once. A trigger
  refuses the booking that would overfill a class, which is what stopped the 9th booking for the
  8-place Strength class on 7 Feb. Nothing can be deleted while a booking or a history row still
  points to it. These rules hold whether the change comes from the Java program, from psql or
  from anything else.

**Recording who changed a price or a booking, and when.** Price changes already work. A change
adds a `plan_history` row with the employee who made it (`changed_by`) and the date
(`changed_on`), then updates the price on `plan`. To track bookings moved to another session, you
add one new table. Nothing existing has to change:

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

It saves the old session, the new session, when it happened and which employee did it. It uses
a full date and time, not just a date, because a booking can be moved twice in one day.

**Where the member notes belong.** They stay in PostgreSQL, in the `member_notes` column. Six of
the eleven members in the data have a note, each one short line, and three are health
information: an injury, asthma and a pregnancy.

- A note belongs to one member and is read with that member, so a column on `member` is enough.
  There's no join and no second system to keep in step.
- Health information has to be protected. One column is one place to lock down, and it's backed
  up with the rest of the member's record. A separate document database would be a second place
  to secure.
- A document database pays off when records are large, vary a lot in shape, or need heavy text
  search. None of that is true here. If notes later need tags or dates, a `jsonb` column or a
  `member_note` table in the same database can handle that first.

## One Improvement Beyond the Brief

**What it is.** Pseudonymised analytics lets the business study its bookings without seeing
who its members are. Each member gets a random code, like
`3f2a9c1e-5b7d-4e21-9a0c-8d6f1b2e4c73`. An analyst sees the code instead of the member's name,
email, phone or health notes. A member always keeps the same code, so the analyst can still
count bookings, compare classes and spot members who stopped coming. Only the owner can turn a
code back into a person.

The analyst can answer questions 1 to 3 (how full classes were, which trainers are most booked,
who stopped coming). Questions 4 and 5 are about one named member, so only the owner can answer
them.

**Why it's worth it.** The bookings are the studio's best source of insight into its customers.
This feature lets the business use that insight, and share it, safely:

- **See what customers want.** Which classes and times fill up, and which don't, so the studio
  can add or drop sessions.
- **Spot customers before they leave.** The analyst finds the codes of members who stopped
  coming. The owner turns them into names and calls them.
- **Understand how customers pay.** Which plans customers actually book on, to guide prices and
  offers.
- **Let more people help.** A marketer, consultant or trainer can study the data without seeing
  anyone's personal details.
- **Stay safe.** Ghana's Data Protection Act (2012) says to use only the personal data a job
  needs, and treats health data as special. A leaked analyst file holds only codes.

**How it works.**

- A new column, `pseudonym`, on the member table holds each member's random code. New members
  get one automatically.
- Three views (saved queries) show members, sessions and bookings with the code in place of the
  person. They live in their own area of the database, `akoma_analytics`.
- An `akoma_analyst` account can read those three views and nothing else. It can't open the real
  member table. The account can't log in by itself: you attach it to a real login.
- The owner looks up who is behind a code with
  `SELECT member_name, member_email FROM akoma.member WHERE pseudonym = '<code>';`
- If an analyst leaves, the owner can give everyone new codes, so old files match no one:
  `UPDATE akoma.member SET pseudonym = gen_random_uuid();`
- Old bookings have no booking time (decision 17), so the analyst can only study booking times
  for new bookings.

**Trying it.**

```bash
docker exec -i labdb psql -U postgres -v ON_ERROR_STOP=1 < sql/analytics/a1_lapsed_members_pseudonymised.sql
```

You'll see two lists. The first is what the analyst sees: the codes of members who stopped
coming. The second is the owner turning those codes back into names, and it shows the same
three people as question 3.

To see the analyst being blocked from the real member table:

```bash
docker exec -i labdb psql -U postgres -c "SET ROLE akoma_analyst; SELECT * FROM akoma.member;"
# ERROR:  permission denied for schema akoma
```

Automatic tests check that the analyst can't open the member or booking tables, that no
analyst view shows a name, email, phone or note, that the owner's lookup matches question 3,
and that running the feature's file again keeps everyone's code.
