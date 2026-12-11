-- A1: Q3 (members with no class booked in the last 30 days) answered by the analyst, who never sees who the members are.
SET TIME ZONE 'Africa/Accra';

SET ROLE akoma_analyst;

SELECT m.pseudonym,
       m.current_plan
FROM akoma_analytics.member m
WHERE NOT EXISTS (
    SELECT 1
    FROM akoma_analytics.booking b
    WHERE b.pseudonym = m.pseudonym
      AND b.class_datetime >= '2025-01-30'
      AND b.class_datetime <  '2025-03-01')
ORDER BY m.pseudonym;

RESET ROLE;

-- The owner turns the analyst's list back into members to contact.
SELECT m.pseudonym,
       m.member_name,
       m.member_email
FROM akoma.member m
WHERE NOT EXISTS (
    SELECT 1
    FROM akoma.class_booking b
    JOIN akoma.class_session s ON s.class_session_id = b.class_session_id
    WHERE b.member_id = m.member_id
      AND s.class_datetime >= '2025-01-30'
      AND s.class_datetime <  '2025-03-01')
ORDER BY m.pseudonym;
