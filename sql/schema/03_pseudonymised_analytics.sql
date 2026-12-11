-- Pseudonymised analytics, PostgreSQL 17. Run after 01_schema.sql and 02_seed.sql.

-- akoma_analyst reads members, sessions and bookings with each member shown only as a
-- random code. It has no access to the akoma schema, so names, emails, phones
-- and health notes stay with the owner.

BEGIN;

-- IF NOT EXISTS keeps every member's code when this file runs again.
-- New members get a code automatically from the default.
ALTER TABLE akoma.member
    ADD COLUMN IF NOT EXISTS pseudonym uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE;

DROP SCHEMA IF EXISTS akoma_analytics CASCADE;
CREATE SCHEMA akoma_analytics;

CREATE VIEW akoma_analytics.member AS
SELECT m.pseudonym,
       p.plan_name AS current_plan
FROM akoma.member m
JOIN akoma.plan p ON p.plan_id = m.current_plan;

CREATE VIEW akoma_analytics.session AS
SELECT s.class_session_id,
       ct.class_name,
       t.trainer_name,
       s.class_datetime,
       s.class_capacity
FROM akoma.class_session s
JOIN akoma.class_type ct ON ct.class_type_id = s.class_type_id
JOIN akoma.trainer t     ON t.trainer_id     = s.trainer_id;

CREATE VIEW akoma_analytics.booking AS
SELECT m.pseudonym,
       s.class_session_id,
       s.class_name,
       s.trainer_name,
       s.class_datetime,
       p.plan_name AS plan_at_booking,
       b.booked_at
FROM akoma.class_booking b
JOIN akoma.member m            ON m.member_id        = b.member_id
JOIN akoma_analytics.session s ON s.class_session_id = b.class_session_id
JOIN akoma.plan p              ON p.plan_id          = b.plan_id;

-- Roles belong to the whole server, not one database, so a second
-- CREATE ROLE would fail. Create it only if it is missing.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'akoma_analyst') THEN
        CREATE ROLE akoma_analyst NOLOGIN;
    END IF;
END;
$$;

-- The views read the akoma tables with their owner's rights, so the analyst
-- needs a grant on the views only, never on akoma itself.
GRANT USAGE  ON SCHEMA akoma_analytics TO akoma_analyst;
GRANT SELECT ON ALL TABLES IN SCHEMA akoma_analytics TO akoma_analyst;

COMMIT;
