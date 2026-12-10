-- =====================================================================
-- Akoma Fitness Studio: seed data
-- Loads class_bookings.csv, plans.csv and plan_changes.csv (embedded below
-- as raw rows) into the akoma schema created by 01_schema.sql.
--
-- Run:  psql -d akoma -v ON_ERROR_STOP=1 -f 02_seed.sql
-- Safe to re-run: it empties the akoma tables first.
--
-- Cleaning rules applied (each one is marked in the SQL below):
--   R1  Emails are lower-cased, so KWAME.O@example.com is Kwame Owusu.
--   R2  A member booked twice into the same session keeps the earliest
--       booking only (source booking 95 duplicates booking 6).
--   R3  The plan stored on each booking is the plan the member was on at the
--       time of the class, worked out from plan_changes.csv -- NOT the
--       current_plan column of the bookings file, which is the plan at export.
--       A change dated D applies to classes from the start of day D.
--   R4  Sessions booked past capacity keep their earliest bookings (lowest
--       source booking_id) up to capacity; the rest are not loaded
--       (Strength, 2025-02-07 12:00 has 9 bookings for 8 places).
--   R5  "changed_by" labels become employees: "Front desk (Esi)" is Esi with
--       role Front desk; "Owner" has no name in the data, so the employee is
--       stored as "Owner (name not recorded)" -- rename once known.
--   R6  Source booking_ids are kept, so the database matches the spreadsheet.
-- Rows not loaded are kept in staging.rejected_booking with the reason.
-- =====================================================================

BEGIN;

SET TIME ZONE 'Africa/Accra';
SET search_path = akoma;

TRUNCATE class_booking, class_session, class_type, trainer,
         member_plan_changes, member, plan_history, plan,
         employee_history, employee, role
RESTART IDENTITY CASCADE;

-- ---------------------------------------------------------------------
-- 1. Raw rows exactly as they appear in the CSV files
-- ---------------------------------------------------------------------
DROP SCHEMA IF EXISTS staging CASCADE;
CREATE SCHEMA staging;

CREATE TABLE staging.raw_booking (
    booking_id text, member_name text, member_email text, member_phone text,
    current_plan text, class_name text, trainer text, class_capacity text,
    class_datetime text, member_notes text
);
CREATE TABLE staging.raw_plan (plan text, price_ghs text, billing text);
CREATE TABLE staging.raw_plan_change (
    member_email text, old_plan text, new_plan text, changed_on text, changed_by text
);
CREATE TABLE staging.rejected_booking (
    source_booking_id integer, member_email text, class_name text,
    class_datetime text, reason text
);

INSERT INTO staging.raw_booking (booking_id, member_name, member_email, member_phone, current_plan, class_name, trainer, class_capacity, class_datetime, member_notes) VALUES
    ('1', 'Ama Darko', 'ama.d@example.com', '0244332211', 'MONTHLY', 'HIIT', 'Daniel K.', '10', '2025-02-03 07:00', NULL),
    ('2', 'Kwame Owusu', 'kwame.o@example.com', '0201234567', 'MONTHLY', 'HIIT', 'Daniel K.', '10', '2025-02-03 07:00', NULL),
    ('3', 'Akosua Mensah', 'akosua.m@example.com', '0244000111', 'MONTHLY', 'HIIT', 'Daniel K.', '10', '2025-02-03 07:00', 'Knee injury, avoid high-impact moves'),
    ('4', 'Esi Quaye', 'esi.q@example.com', '0244880007', 'CLASS_PACK', 'HIIT', 'Daniel K.', '10', '2025-02-03 07:00', 'Asthma, keep inhaler nearby'),
    ('5', 'Yaw Antwi', 'yaw.a@example.com', '0208765432', 'CLASS_PACK', 'HIIT', 'Daniel K.', '10', '2025-02-03 07:00', 'Wants to lose 5 kg'),
    ('6', 'Kwame Owusu', 'kwame.o@example.com', '0201234567', 'MONTHLY', 'Pilates', 'Comfort A.', '8', '2025-02-04 12:00', NULL),
    ('7', 'Ama Darko', 'ama.d@example.com', '0244332211', 'MONTHLY', 'Pilates', 'Comfort A.', '8', '2025-02-04 12:00', NULL),
    ('8', 'Akosua Mensah', 'akosua.m@example.com', '0244000111', 'MONTHLY', 'Pilates', 'Comfort A.', '8', '2025-02-04 12:00', 'Knee injury, avoid high-impact moves'),
    ('9', 'Efua Sarpong', 'efua.s@example.com', '0246677889', 'MONTHLY', 'Pilates', 'Comfort A.', '8', '2025-02-04 12:00', NULL),
    ('10', 'Yaw Antwi', 'yaw.a@example.com', '0208765432', 'CLASS_PACK', 'Pilates', 'Comfort A.', '8', '2025-02-04 12:00', 'Wants to lose 5 kg'),
    ('11', 'Esi Quaye', 'esi.q@example.com', '0244880007', 'CLASS_PACK', 'Yoga', 'Comfort A.', '12', '2025-02-05 18:00', 'Asthma, keep inhaler nearby'),
    ('12', 'Kwame Owusu', 'kwame.o@example.com', '0201234567', 'MONTHLY', 'Yoga', 'Comfort A.', '12', '2025-02-05 18:00', NULL),
    ('13', 'Ama Darko', 'ama.d@example.com', '0244332211', 'MONTHLY', 'Yoga', 'Comfort A.', '12', '2025-02-05 18:00', NULL),
    ('14', 'Yaw Antwi', 'yaw.a@example.com', '0208765432', 'CLASS_PACK', 'Yoga', 'Comfort A.', '12', '2025-02-05 18:00', 'Wants to lose 5 kg'),
    ('15', 'Nana Asante', 'nana.a@example.com', '0277001122', 'PAY_AS_YOU_GO', 'Yoga', 'Comfort A.', '12', '2025-02-05 18:00', 'Pregnant, cleared by doctor for gentle classes'),
    ('16', 'Akosua Mensah', 'akosua.m@example.com', '0244000111', 'MONTHLY', 'Yoga', 'Comfort A.', '12', '2025-02-05 18:00', 'Knee injury, avoid high-impact moves'),
    ('17', 'Yaa Boateng', 'yaa.b@example.com', '0209988776', 'CLASS_PACK', 'Yoga', 'Comfort A.', '12', '2025-02-05 18:00', 'Training for a 10k in April'),
    ('18', 'Kofi Adjei', 'kofi.a@example.com', '0559911223', 'CLASS_PACK', 'Yoga', 'Comfort A.', '12', '2025-02-05 18:00', 'Prefers morning classes'),
    ('19', 'Efua Sarpong', 'efua.s@example.com', '0246677889', 'MONTHLY', 'Yoga', 'Comfort A.', '12', '2025-02-05 18:00', NULL),
    ('20', 'Nana Asante', 'nana.a@example.com', '0277001122', 'PAY_AS_YOU_GO', 'Spin', 'Daniel K.', '10', '2025-02-06 07:00', 'Pregnant, cleared by doctor for gentle classes'),
    ('21', 'Akosua Mensah', 'akosua.m@example.com', '0244000111', 'MONTHLY', 'Spin', 'Daniel K.', '10', '2025-02-06 07:00', 'Knee injury, avoid high-impact moves'),
    ('22', 'Efua Sarpong', 'efua.s@example.com', '0246677889', 'MONTHLY', 'Spin', 'Daniel K.', '10', '2025-02-06 07:00', NULL),
    ('23', 'Yaw Antwi', 'yaw.a@example.com', '0208765432', 'CLASS_PACK', 'Spin', 'Daniel K.', '10', '2025-02-06 07:00', 'Wants to lose 5 kg'),
    ('24', 'Ama Darko', 'ama.d@example.com', '0244332211', 'MONTHLY', 'Spin', 'Daniel K.', '10', '2025-02-06 07:00', NULL),
    ('25', 'Kofi Adjei', 'kofi.a@example.com', '0559911223', 'CLASS_PACK', 'Yoga', 'Comfort A.', '12', '2025-02-10 12:00', 'Prefers morning classes'),
    ('26', 'Kwame Owusu', 'kwame.o@example.com', '0201234567', 'MONTHLY', 'Yoga', 'Comfort A.', '12', '2025-02-10 12:00', NULL),
    ('27', 'Yaw Antwi', 'yaw.a@example.com', '0208765432', 'CLASS_PACK', 'Yoga', 'Comfort A.', '12', '2025-02-10 12:00', 'Wants to lose 5 kg'),
    ('28', 'Efua Sarpong', 'efua.s@example.com', '0246677889', 'MONTHLY', 'Yoga', 'Comfort A.', '12', '2025-02-10 12:00', NULL),
    ('29', 'Akosua Mensah', 'akosua.m@example.com', '0244000111', 'MONTHLY', 'Yoga', 'Comfort A.', '12', '2025-02-10 12:00', 'Knee injury, avoid high-impact moves'),
    ('30', 'Yaa Boateng', 'yaa.b@example.com', '0209988776', 'CLASS_PACK', 'Spin', 'Daniel K.', '10', '2025-02-11 18:00', 'Training for a 10k in April'),
    ('31', 'Nana Asante', 'nana.a@example.com', '0277001122', 'PAY_AS_YOU_GO', 'Spin', 'Daniel K.', '10', '2025-02-11 18:00', 'Pregnant, cleared by doctor for gentle classes'),
    ('32', 'Yaw Antwi', 'yaw.a@example.com', '0208765432', 'CLASS_PACK', 'Strength', 'Priscilla O.', '8', '2025-02-12 07:00', 'Wants to lose 5 kg'),
    ('33', 'Efua Sarpong', 'efua.s@example.com', '0246677889', 'MONTHLY', 'Strength', 'Priscilla O.', '8', '2025-02-12 07:00', NULL),
    ('34', 'Yaa Boateng', 'yaa.b@example.com', '0209988776', 'CLASS_PACK', 'HIIT', 'Daniel K.', '10', '2025-02-13 12:00', 'Training for a 10k in April'),
    ('35', 'Nana Asante', 'nana.a@example.com', '0277001122', 'PAY_AS_YOU_GO', 'HIIT', 'Daniel K.', '10', '2025-02-13 12:00', 'Pregnant, cleared by doctor for gentle classes'),
    ('36', 'Efua Sarpong', 'efua.s@example.com', '0246677889', 'MONTHLY', 'HIIT', 'Daniel K.', '10', '2025-02-13 12:00', NULL),
    ('37', 'Kofi Adjei', 'kofi.a@example.com', '0559911223', 'CLASS_PACK', 'HIIT', 'Daniel K.', '10', '2025-02-13 12:00', 'Prefers morning classes'),
    ('38', 'Ama Darko', 'ama.d@example.com', '0244332211', 'MONTHLY', 'HIIT', 'Daniel K.', '10', '2025-02-13 12:00', NULL),
    ('39', 'Ama Darko', 'ama.d@example.com', '0244332211', 'MONTHLY', 'Pilates', 'Comfort A.', '8', '2025-02-14 18:00', NULL),
    ('40', 'Kwame Owusu', 'kwame.o@example.com', '0201234567', 'MONTHLY', 'Pilates', 'Comfort A.', '8', '2025-02-14 18:00', NULL),
    ('41', 'Esi Quaye', 'esi.q@example.com', '0244880007', 'CLASS_PACK', 'Pilates', 'Comfort A.', '8', '2025-02-14 18:00', 'Asthma, keep inhaler nearby'),
    ('42', 'Nana Asante', 'nana.a@example.com', '0277001122', 'PAY_AS_YOU_GO', 'Pilates', 'Comfort A.', '8', '2025-02-14 18:00', 'Pregnant, cleared by doctor for gentle classes'),
    ('43', 'Efua Sarpong', 'efua.s@example.com', '0246677889', 'MONTHLY', 'Pilates', 'Comfort A.', '8', '2025-02-14 18:00', NULL),
    ('44', 'Akosua Mensah', 'akosua.m@example.com', '0244000111', 'MONTHLY', 'Strength', 'Priscilla O.', '8', '2025-02-17 18:00', 'Knee injury, avoid high-impact moves'),
    ('45', 'Nana Asante', 'nana.a@example.com', '0277001122', 'PAY_AS_YOU_GO', 'Strength', 'Priscilla O.', '8', '2025-02-17 18:00', 'Pregnant, cleared by doctor for gentle classes'),
    ('46', 'Ama Darko', 'ama.d@example.com', '0244332211', 'MONTHLY', 'Strength', 'Priscilla O.', '8', '2025-02-17 18:00', NULL),
    ('47', 'Efua Sarpong', 'efua.s@example.com', '0246677889', 'MONTHLY', 'Strength', 'Priscilla O.', '8', '2025-02-17 18:00', NULL),
    ('48', 'Kwame Owusu', 'kwame.o@example.com', '0201234567', 'MONTHLY', 'Strength', 'Priscilla O.', '8', '2025-02-17 18:00', NULL),
    ('49', 'Kofi Adjei', 'kofi.a@example.com', '0559911223', 'CLASS_PACK', 'HIIT', 'Daniel K.', '10', '2025-02-18 07:00', 'Prefers morning classes'),
    ('50', 'Efua Sarpong', 'efua.s@example.com', '0246677889', 'MONTHLY', 'HIIT', 'Daniel K.', '10', '2025-02-18 07:00', NULL),
    ('51', 'Kwame Owusu', 'kwame.o@example.com', '0201234567', 'MONTHLY', 'HIIT', 'Daniel K.', '10', '2025-02-18 07:00', NULL),
    ('52', 'Yaa Boateng', 'yaa.b@example.com', '0209988776', 'CLASS_PACK', 'HIIT', 'Daniel K.', '10', '2025-02-18 07:00', 'Training for a 10k in April'),
    ('53', 'Efua Sarpong', 'efua.s@example.com', '0246677889', 'MONTHLY', 'Pilates', 'Comfort A.', '8', '2025-02-19 12:00', NULL),
    ('54', 'Nana Asante', 'nana.a@example.com', '0277001122', 'PAY_AS_YOU_GO', 'Pilates', 'Comfort A.', '8', '2025-02-19 12:00', 'Pregnant, cleared by doctor for gentle classes'),
    ('55', 'Akosua Mensah', 'akosua.m@example.com', '0244000111', 'MONTHLY', 'Pilates', 'Comfort A.', '8', '2025-02-19 12:00', 'Knee injury, avoid high-impact moves'),
    ('56', 'Esi Quaye', 'esi.q@example.com', '0244880007', 'CLASS_PACK', 'Pilates', 'Comfort A.', '8', '2025-02-19 12:00', 'Asthma, keep inhaler nearby'),
    ('57', 'Efua Sarpong', 'efua.s@example.com', '0246677889', 'MONTHLY', 'Yoga', 'Comfort A.', '12', '2025-02-20 18:00', NULL),
    ('58', 'Esi Quaye', 'esi.q@example.com', '0244880007', 'CLASS_PACK', 'Yoga', 'Comfort A.', '12', '2025-02-20 18:00', 'Asthma, keep inhaler nearby'),
    ('59', 'Yaw Antwi', 'yaw.a@example.com', '0208765432', 'CLASS_PACK', 'Yoga', 'Comfort A.', '12', '2025-02-20 18:00', 'Wants to lose 5 kg'),
    ('60', 'Nana Asante', 'nana.a@example.com', '0277001122', 'PAY_AS_YOU_GO', 'Yoga', 'Comfort A.', '12', '2025-02-20 18:00', 'Pregnant, cleared by doctor for gentle classes'),
    ('61', 'Akosua Mensah', 'akosua.m@example.com', '0244000111', 'MONTHLY', 'Spin', 'Daniel K.', '10', '2025-02-21 07:00', 'Knee injury, avoid high-impact moves'),
    ('62', 'Nana Asante', 'nana.a@example.com', '0277001122', 'PAY_AS_YOU_GO', 'Spin', 'Daniel K.', '10', '2025-02-21 07:00', 'Pregnant, cleared by doctor for gentle classes'),
    ('63', 'Yaw Antwi', 'yaw.a@example.com', '0208765432', 'CLASS_PACK', 'Spin', 'Daniel K.', '10', '2025-02-21 07:00', 'Wants to lose 5 kg'),
    ('64', 'Esi Quaye', 'esi.q@example.com', '0244880007', 'CLASS_PACK', 'Pilates', 'Comfort A.', '8', '2025-02-24 07:00', 'Asthma, keep inhaler nearby'),
    ('65', 'Yaa Boateng', 'yaa.b@example.com', '0209988776', 'CLASS_PACK', 'Pilates', 'Comfort A.', '8', '2025-02-24 07:00', 'Training for a 10k in April'),
    ('66', 'Efua Sarpong', 'efua.s@example.com', '0246677889', 'MONTHLY', 'Pilates', 'Comfort A.', '8', '2025-02-24 07:00', NULL),
    ('67', 'Kofi Adjei', 'kofi.a@example.com', '0559911223', 'CLASS_PACK', 'Pilates', 'Comfort A.', '8', '2025-02-24 07:00', 'Prefers morning classes'),
    ('68', 'Yaw Antwi', 'yaw.a@example.com', '0208765432', 'CLASS_PACK', 'Pilates', 'Comfort A.', '8', '2025-02-24 07:00', 'Wants to lose 5 kg'),
    ('69', 'Kwame Owusu', 'kwame.o@example.com', '0201234567', 'MONTHLY', 'Pilates', 'Comfort A.', '8', '2025-02-24 07:00', NULL),
    ('70', 'Akosua Mensah', 'akosua.m@example.com', '0244000111', 'MONTHLY', 'Yoga', 'Comfort A.', '12', '2025-02-25 12:00', 'Knee injury, avoid high-impact moves'),
    ('71', 'Ama Darko', 'ama.d@example.com', '0244332211', 'MONTHLY', 'Yoga', 'Comfort A.', '12', '2025-02-25 12:00', NULL),
    ('72', 'Nana Asante', 'nana.a@example.com', '0277001122', 'PAY_AS_YOU_GO', 'Yoga', 'Comfort A.', '12', '2025-02-25 12:00', 'Pregnant, cleared by doctor for gentle classes'),
    ('73', 'Esi Quaye', 'esi.q@example.com', '0244880007', 'CLASS_PACK', 'Yoga', 'Comfort A.', '12', '2025-02-25 12:00', 'Asthma, keep inhaler nearby'),
    ('74', 'Kwame Owusu', 'kwame.o@example.com', '0201234567', 'MONTHLY', 'Yoga', 'Comfort A.', '12', '2025-02-25 12:00', NULL),
    ('75', 'Efua Sarpong', 'efua.s@example.com', '0246677889', 'MONTHLY', 'Yoga', 'Comfort A.', '12', '2025-02-25 12:00', NULL),
    ('76', 'Kofi Adjei', 'kofi.a@example.com', '0559911223', 'CLASS_PACK', 'Spin', 'Daniel K.', '10', '2025-02-26 18:00', 'Prefers morning classes'),
    ('77', 'Yaa Boateng', 'yaa.b@example.com', '0209988776', 'CLASS_PACK', 'Spin', 'Daniel K.', '10', '2025-02-26 18:00', 'Training for a 10k in April'),
    ('78', 'Nana Asante', 'nana.a@example.com', '0277001122', 'PAY_AS_YOU_GO', 'Spin', 'Daniel K.', '10', '2025-02-26 18:00', 'Pregnant, cleared by doctor for gentle classes'),
    ('79', 'Yaa Boateng', 'yaa.b@example.com', '0209988776', 'CLASS_PACK', 'Strength', 'Priscilla O.', '8', '2025-02-27 07:00', 'Training for a 10k in April'),
    ('80', 'Efua Sarpong', 'efua.s@example.com', '0246677889', 'MONTHLY', 'Strength', 'Priscilla O.', '8', '2025-02-27 07:00', NULL),
    ('81', 'Yaw Antwi', 'yaw.a@example.com', '0208765432', 'CLASS_PACK', 'Strength', 'Priscilla O.', '8', '2025-02-27 07:00', 'Wants to lose 5 kg'),
    ('82', 'Akosua Mensah', 'akosua.m@example.com', '0244000111', 'MONTHLY', 'Strength', 'Priscilla O.', '8', '2025-02-27 07:00', 'Knee injury, avoid high-impact moves'),
    ('83', 'Nana Asante', 'nana.a@example.com', '0277001122', 'PAY_AS_YOU_GO', 'Strength', 'Priscilla O.', '8', '2025-02-27 07:00', 'Pregnant, cleared by doctor for gentle classes'),
    ('84', 'Kojo Anane', 'kojo.a@example.com', '0201110002', 'PAY_AS_YOU_GO', 'Yoga', 'Comfort A.', '12', '2025-01-20 07:00', NULL),
    ('85', 'Abena Osei', 'abena.o@example.com', '0209990003', 'MONTHLY', 'Yoga', 'Comfort A.', '12', '2025-01-20 07:00', NULL),
    ('86', 'Akosua Mensah', 'akosua.m@example.com', '0244000111', 'MONTHLY', 'Strength', 'Priscilla O.', '8', '2025-02-07 12:00', 'Knee injury, avoid high-impact moves'),
    ('87', 'Kwame Owusu', 'kwame.o@example.com', '0201234567', 'MONTHLY', 'Strength', 'Priscilla O.', '8', '2025-02-07 12:00', NULL),
    ('88', 'Yaa Boateng', 'yaa.b@example.com', '0209988776', 'CLASS_PACK', 'Strength', 'Priscilla O.', '8', '2025-02-07 12:00', 'Training for a 10k in April'),
    ('89', 'Kofi Adjei', 'kofi.a@example.com', '0559911223', 'CLASS_PACK', 'Strength', 'Priscilla O.', '8', '2025-02-07 12:00', 'Prefers morning classes'),
    ('90', 'Efua Sarpong', 'efua.s@example.com', '0246677889', 'MONTHLY', 'Strength', 'Priscilla O.', '8', '2025-02-07 12:00', NULL),
    ('91', 'Nana Asante', 'nana.a@example.com', '0277001122', 'PAY_AS_YOU_GO', 'Strength', 'Priscilla O.', '8', '2025-02-07 12:00', 'Pregnant, cleared by doctor for gentle classes'),
    ('92', 'Ama Darko', 'ama.d@example.com', '0244332211', 'MONTHLY', 'Strength', 'Priscilla O.', '8', '2025-02-07 12:00', NULL),
    ('93', 'Yaw Antwi', 'yaw.a@example.com', '0208765432', 'CLASS_PACK', 'Strength', 'Priscilla O.', '8', '2025-02-07 12:00', 'Wants to lose 5 kg'),
    ('94', 'Esi Quaye', 'esi.q@example.com', '0244880007', 'CLASS_PACK', 'Strength', 'Priscilla O.', '8', '2025-02-07 12:00', 'Asthma, keep inhaler nearby'),
    ('95', 'Kwame Owusu', 'KWAME.O@example.com', '0201234567', 'MONTHLY', 'Pilates', 'Comfort A.', '8', '2025-02-04 12:00', NULL);

INSERT INTO staging.raw_plan (plan, price_ghs, billing) VALUES
    ('MONTHLY', '200', 'per month'),
    ('CLASS_PACK', '180', 'per 10 classes'),
    ('PAY_AS_YOU_GO', '25', 'per class');

INSERT INTO staging.raw_plan_change (member_email, old_plan, new_plan, changed_on, changed_by) VALUES
    ('kwame.o@example.com', 'PAY_AS_YOU_GO', 'MONTHLY', '2025-02-10', 'Front desk (Esi)'),
    ('yaa.b@example.com', 'MONTHLY', 'CLASS_PACK', '2025-02-14', 'Owner'),
    ('akosua.m@example.com', 'CLASS_PACK', 'MONTHLY', '2025-01-25', 'Front desk (Esi)');

-- Typed, cleaned view of the bookings file (R1)
CREATE VIEW staging.booking AS
SELECT booking_id::integer              AS source_booking_id,
       btrim(member_name)               AS member_name,
       lower(btrim(member_email))       AS member_email,     -- R1
       btrim(member_phone)              AS member_phone,
       btrim(current_plan)              AS current_plan,
       btrim(class_name)                AS class_name,
       btrim(trainer)                   AS trainer,
       class_capacity::smallint         AS class_capacity,
       class_datetime::timestamptz      AS class_datetime,
       NULLIF(btrim(member_notes), '')  AS member_notes
FROM staging.raw_booking;

-- Stop if one member appears with conflicting details, or one session
-- with conflicting capacities: the load would otherwise pick one silently.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM staging.booking GROUP BY member_email
               HAVING count(DISTINCT (member_name, member_phone, current_plan,
                                      coalesce(member_notes, ''))) > 1) THEN
        RAISE EXCEPTION 'A member email has conflicting name/phone/plan/notes in the bookings file';
    END IF;
    IF EXISTS (SELECT 1 FROM staging.booking GROUP BY class_name, trainer, class_datetime
               HAVING count(DISTINCT class_capacity) > 1) THEN
        RAISE EXCEPTION 'A class session has conflicting capacities in the bookings file';
    END IF;
END $$;

-- ---------------------------------------------------------------------
-- 2. Staff (R5)
-- ---------------------------------------------------------------------
CREATE VIEW staging.staff AS
SELECT DISTINCT
       btrim(changed_by)                                              AS label,
       btrim(regexp_replace(changed_by, '\s*\(.*\)\s*$', ''))         AS role_title,
       coalesce(btrim(substring(changed_by from '\(([^)]*)\)')),
                btrim(changed_by) || ' (name not recorded)')          AS employee_name
FROM staging.raw_plan_change;

INSERT INTO role (title)
SELECT DISTINCT role_title FROM staging.staff ORDER BY role_title;

INSERT INTO employee (role_id, employee_name)
SELECT r.role_id, s.employee_name
FROM staging.staff s JOIN role r ON r.title = s.role_title
ORDER BY s.employee_name;

-- plan_history stays empty: plans.csv gives no date the prices started.

-- ---------------------------------------------------------------------
-- 3. Plans
-- ---------------------------------------------------------------------
INSERT INTO plan (plan_name, price_ghs, billing)
SELECT btrim(plan), price_ghs::numeric(10,2), btrim(billing)
FROM staging.raw_plan
ORDER BY price_ghs::numeric DESC;

-- ---------------------------------------------------------------------
-- 4. Members (one row per lower-cased email)
-- ---------------------------------------------------------------------
INSERT INTO member (member_name, member_email, member_phone, current_plan, member_notes)
SELECT DISTINCT ON (b.member_email)
       b.member_name, b.member_email, b.member_phone, p.plan_id, b.member_notes
FROM staging.booking b
JOIN plan p ON p.plan_name = b.current_plan
ORDER BY b.member_email, b.source_booking_id;

INSERT INTO member_plan_changes (member_id, old_plan, new_plan, changed_on, changed_by)
SELECT m.member_id, po.plan_id, pn.plan_id, c.changed_on::date, e.employee_id
FROM staging.raw_plan_change c
JOIN member   m  ON m.member_email = lower(btrim(c.member_email))
JOIN plan     po ON po.plan_name   = btrim(c.old_plan)
JOIN plan     pn ON pn.plan_name   = btrim(c.new_plan)
JOIN staging.staff s ON s.label    = btrim(c.changed_by)
JOIN employee e  ON e.employee_name = s.employee_name
ORDER BY c.changed_on::date;

-- Every plan change must have matched a member, plan and employee.
DO $$
BEGIN
    IF (SELECT count(*) FROM member_plan_changes) <> (SELECT count(*) FROM staging.raw_plan_change) THEN
        RAISE EXCEPTION 'Some rows of plan_changes.csv did not match a member, plan or employee';
    END IF;
END $$;

-- Each employee held their role at least from their first recorded change.
INSERT INTO employee_history (role_id, employee_id, changed_on)
SELECT e.role_id, e.employee_id, min(c.changed_on)
FROM employee e
JOIN member_plan_changes c ON c.changed_by = e.employee_id
GROUP BY e.employee_id, e.role_id
ORDER BY e.employee_id;

-- ---------------------------------------------------------------------
-- 5. Trainers, class types, sessions
-- ---------------------------------------------------------------------
INSERT INTO trainer (trainer_name)
SELECT DISTINCT trainer FROM staging.booking ORDER BY trainer;

INSERT INTO class_type (class_name)
SELECT DISTINCT class_name FROM staging.booking ORDER BY class_name;

INSERT INTO class_session (class_type_id, class_datetime, class_capacity, trainer_id)
SELECT DISTINCT ct.class_type_id, b.class_datetime, b.class_capacity, t.trainer_id
FROM staging.booking b
JOIN class_type ct ON ct.class_name   = b.class_name
JOIN trainer    t  ON t.trainer_name  = b.trainer
ORDER BY b.class_datetime;

-- ---------------------------------------------------------------------
-- 6. Bookings
-- ---------------------------------------------------------------------
CREATE VIEW staging.booking_linked AS
SELECT b.source_booking_id, b.member_email, b.class_name, b.class_datetime,
       m.member_id, m.current_plan, s.class_session_id, s.class_capacity,
       -- R2: number each member's rows within a session
       row_number() OVER w                     AS copy_no,
       first_value(b.source_booking_id) OVER w AS first_booking_id
FROM staging.booking b
JOIN member        m  ON m.member_email   = b.member_email
JOIN class_type    ct ON ct.class_name    = b.class_name
JOIN trainer       t  ON t.trainer_name   = b.trainer
JOIN class_session s  ON s.class_type_id  = ct.class_type_id
                     AND s.trainer_id     = t.trainer_id
                     AND s.class_datetime = b.class_datetime
WINDOW w AS (PARTITION BY m.member_id, s.class_session_id ORDER BY b.source_booking_id);

CREATE VIEW staging.booking_resolved AS
SELECT l.*,
       -- R4: first come, first served within each session
       row_number() OVER (PARTITION BY l.class_session_id
                          ORDER BY l.source_booking_id) AS place_no,
       -- R3: plan in force on the day of the class
       coalesce(
           (SELECT c.new_plan FROM member_plan_changes c
             WHERE c.member_id = l.member_id
               AND c.changed_on <= l.class_datetime::date
             ORDER BY c.changed_on DESC LIMIT 1),
           (SELECT c.old_plan FROM member_plan_changes c
             WHERE c.member_id = l.member_id
               AND c.changed_on > l.class_datetime::date
             ORDER BY c.changed_on ASC LIMIT 1),
           l.current_plan) AS plan_at_class
FROM staging.booking_linked l
WHERE l.copy_no = 1;

-- R6: keep source booking ids. The capacity trigger stays switched on,
-- so it checks every row loaded here.
INSERT INTO class_booking (booking_id, member_id, class_session_id, booked_at, plan_id)
OVERRIDING SYSTEM VALUE
SELECT source_booking_id, member_id, class_session_id, NULL, plan_at_class
FROM staging.booking_resolved
WHERE place_no <= class_capacity
ORDER BY source_booking_id;

-- New bookings continue numbering after the highest SOURCE id, so a new
-- booking never reuses the id of a spreadsheet row that was not loaded (R6).
SELECT setval(pg_get_serial_sequence('akoma.class_booking', 'booking_id'),
              (SELECT max(source_booking_id) FROM staging.booking));

-- ---------------------------------------------------------------------
-- 7. Record what was not loaded, and why
-- ---------------------------------------------------------------------
INSERT INTO staging.rejected_booking
SELECT source_booking_id, member_email, class_name, class_datetime::text,
       'Duplicate of booking ' || first_booking_id || ' (same member, same session)'
FROM staging.booking_linked
WHERE copy_no > 1
UNION ALL
SELECT source_booking_id, member_email, class_name, class_datetime::text,
       'Session full: place ' || place_no || ' of ' || class_capacity
FROM staging.booking_resolved
WHERE place_no > class_capacity
ORDER BY 1;

-- Every source row is either loaded or explained.
DO $$
BEGIN
    IF (SELECT count(*) FROM akoma.class_booking) + (SELECT count(*) FROM staging.rejected_booking)
       <> (SELECT count(*) FROM staging.raw_booking) THEN
        RAISE EXCEPTION 'Booking counts do not add up';
    END IF;
END $$;

-- The raw rows repeat every member's health notes; member keeps the only copy.
DROP VIEW  staging.booking_resolved, staging.booking_linked, staging.booking, staging.staff;
DROP TABLE staging.raw_booking, staging.raw_plan, staging.raw_plan_change;

COMMIT;

-- Summary
SELECT 'members' AS loaded, count(*) FROM akoma.member
UNION ALL SELECT 'class sessions', count(*) FROM akoma.class_session
UNION ALL SELECT 'bookings', count(*) FROM akoma.class_booking
UNION ALL SELECT 'plan changes', count(*) FROM akoma.member_plan_changes
UNION ALL SELECT 'bookings NOT loaded', count(*) FROM staging.rejected_booking;

SELECT * FROM staging.rejected_booking ORDER BY source_booking_id;
