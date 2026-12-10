-- Akoma Fitness Studio schema, PostgreSQL 17.
--
--   CREATE DATABASE akoma
--       TEMPLATE template0
--       ENCODING 'UTF8'
--       LOCALE_PROVIDER builtin
--       BUILTIN_LOCALE 'C.UTF-8';
--
--   psql -d akoma -v ON_ERROR_STOP=1 -f 01_schema.sql
--
-- Every foreign key is ON DELETE RESTRICT. Bookings, plan changes and the
-- history tables are the studio's audit record, so deleting anything they
-- point at is refused, never cascaded.

BEGIN;

DROP SCHEMA IF EXISTS akoma CASCADE;
CREATE SCHEMA akoma;
SET search_path = akoma;

CREATE TABLE role (
    role_id     integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title       text NOT NULL,
    CONSTRAINT role_title_uq UNIQUE (title),
    CONSTRAINT role_title_not_blank CHECK (btrim(title) <> '')
);

CREATE TABLE employee (
    employee_id   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    role_id       integer NOT NULL REFERENCES role (role_id) ON DELETE RESTRICT,
    employee_name text    NOT NULL CHECK (btrim(employee_name) <> '')
);
CREATE INDEX employee_role_idx ON employee (role_id);

CREATE TABLE employee_history (
    employee_history_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    role_id             integer NOT NULL REFERENCES role (role_id) ON DELETE RESTRICT,
    employee_id         integer NOT NULL REFERENCES employee (employee_id) ON DELETE RESTRICT,
    -- NULL when nobody recorded the change.
    changed_by          integer REFERENCES employee (employee_id) ON DELETE RESTRICT,
    changed_on          date    NOT NULL,
    CONSTRAINT employee_history_one_per_day UNIQUE (employee_id, changed_on)
);
CREATE INDEX employee_history_role_idx       ON employee_history (role_id);
CREATE INDEX employee_history_changed_by_idx ON employee_history (changed_by);

CREATE TABLE plan (
    plan_id   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    plan_name text          NOT NULL,
    price_ghs numeric(10,2) NOT NULL CHECK (price_ghs >= 0),
    billing   text          NOT NULL,
    CONSTRAINT plan_name_uq UNIQUE (plan_name)
);

CREATE TABLE plan_history (
    plan_history_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    plan_id         integer       NOT NULL REFERENCES plan (plan_id) ON DELETE RESTRICT,
    plan_name       text          NOT NULL,
    price_ghs       numeric(10,2) NOT NULL CHECK (price_ghs >= 0),
    billing         text          NOT NULL,
    changed_on      date          NOT NULL,
    -- NULL when nobody recorded the change.
    changed_by      integer       REFERENCES employee (employee_id) ON DELETE RESTRICT,
    CONSTRAINT plan_history_one_per_day UNIQUE (plan_id, changed_on)
);
CREATE INDEX plan_history_changed_by_idx ON plan_history (changed_by);

CREATE TABLE member (
    member_id    integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    member_name  text    NOT NULL CHECK (btrim(member_name) <> ''),
    member_email text    NOT NULL CHECK (member_email = lower(member_email)
                                         AND member_email LIKE '%_@_%'),
    member_phone text    NOT NULL CHECK (member_phone ~ '^\+?[0-9]{7,15}$'),
    current_plan integer NOT NULL REFERENCES plan (plan_id) ON DELETE RESTRICT,
    -- Holds health information (injuries, asthma, pregnancy).
    member_notes text,
    CONSTRAINT member_email_uq UNIQUE (member_email)
);
CREATE INDEX member_current_plan_idx ON member (current_plan);
CREATE INDEX member_name_idx         ON member (lower(member_name));

CREATE TABLE member_plan_changes (
    plan_change_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    member_id      integer NOT NULL REFERENCES member (member_id) ON DELETE RESTRICT,
    old_plan       integer NOT NULL REFERENCES plan (plan_id) ON DELETE RESTRICT,
    new_plan       integer NOT NULL REFERENCES plan (plan_id) ON DELETE RESTRICT,
    changed_on     date    NOT NULL,
    changed_by     integer NOT NULL REFERENCES employee (employee_id) ON DELETE RESTRICT,
    CONSTRAINT plan_change_is_a_change CHECK (old_plan <> new_plan),
    CONSTRAINT plan_change_one_per_day UNIQUE (member_id, changed_on)
);
CREATE INDEX member_plan_changes_old_idx        ON member_plan_changes (old_plan);
CREATE INDEX member_plan_changes_new_idx        ON member_plan_changes (new_plan);
CREATE INDEX member_plan_changes_changed_by_idx ON member_plan_changes (changed_by);

CREATE TABLE trainer (
    trainer_id   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    trainer_name text NOT NULL CHECK (btrim(trainer_name) <> ''),
    CONSTRAINT trainer_name_uq UNIQUE (trainer_name)
);

CREATE TABLE class_type (
    class_type_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    class_name    text NOT NULL CHECK (btrim(class_name) <> ''),
    CONSTRAINT class_type_name_uq UNIQUE (class_name)
);

CREATE TABLE class_session (
    class_session_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    class_type_id    integer     NOT NULL REFERENCES class_type (class_type_id) ON DELETE RESTRICT,
    class_datetime   timestamptz NOT NULL,
    class_capacity   smallint    NOT NULL CHECK (class_capacity > 0),
    trainer_id       integer     NOT NULL REFERENCES trainer (trainer_id) ON DELETE RESTRICT,
    CONSTRAINT class_session_trainer_time_uq UNIQUE (trainer_id, class_datetime)
);
CREATE INDEX class_session_datetime_idx ON class_session (class_datetime);
CREATE INDEX class_session_type_idx     ON class_session (class_type_id);

CREATE TABLE class_booking (
    booking_id       integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    member_id        integer     NOT NULL REFERENCES member (member_id) ON DELETE RESTRICT,
    class_session_id integer     NOT NULL REFERENCES class_session (class_session_id) ON DELETE RESTRICT,
    -- NULL for imported bookings, which never recorded it.
    booked_at        timestamptz DEFAULT now(),
    -- The plan at booking time, kept for billing disputes.
    plan_id          integer     NOT NULL REFERENCES plan (plan_id) ON DELETE RESTRICT,
    CONSTRAINT class_booking_member_session_uq UNIQUE (member_id, class_session_id)
);
CREATE INDEX class_booking_session_idx ON class_booking (class_session_id);
CREATE INDEX class_booking_plan_idx    ON class_booking (plan_id);

-- Both trigger functions pin search_path and schema-qualify their tables,
-- so a caller's search_path cannot redirect them to look-alike tables.
CREATE FUNCTION enforce_session_capacity() RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, pg_temp
AS $$
DECLARE
    cap    smallint;
    taken  integer;
BEGIN
    IF TG_OP = 'UPDATE' AND NEW.class_session_id = OLD.class_session_id THEN
        RETURN NEW;
    END IF;

    -- A no-op UPDATE, not SELECT ... FOR UPDATE: under REPEATABLE READ only a
    -- real write makes a concurrent booking fail instead of overfilling.
    UPDATE akoma.class_session
       SET class_capacity = class_capacity
     WHERE class_session_id = NEW.class_session_id
    RETURNING class_capacity INTO cap;

    IF NOT FOUND THEN
        RETURN NEW;            -- the foreign key reports the missing session
    END IF;

    SELECT count(*) INTO taken
      FROM akoma.class_booking
     WHERE class_session_id = NEW.class_session_id;

    IF taken >= cap THEN
        RAISE EXCEPTION 'Class session % is full (% of % places booked)',
              NEW.class_session_id, taken, cap
              USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER class_booking_capacity
BEFORE INSERT OR UPDATE OF class_session_id ON akoma.class_booking
FOR EACH ROW EXECUTE FUNCTION enforce_session_capacity();

CREATE FUNCTION prevent_capacity_below_bookings() RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, pg_temp
AS $$
DECLARE
    taken integer;
BEGIN
    SELECT count(*) INTO taken
      FROM akoma.class_booking
     WHERE class_session_id = NEW.class_session_id;

    IF taken > NEW.class_capacity THEN
        RAISE EXCEPTION 'Class session % already has % bookings; capacity cannot drop to %',
              NEW.class_session_id, taken, NEW.class_capacity
              USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER class_session_capacity_floor
BEFORE UPDATE OF class_capacity ON akoma.class_session
FOR EACH ROW EXECUTE FUNCTION prevent_capacity_below_bookings();

COMMIT;
