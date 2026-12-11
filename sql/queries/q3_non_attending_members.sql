-- Q3: members with no class booked from 30 Jan to 28 Feb 2025 (the last 30 days), including members who never booked.
SET search_path = akoma;
SET TIME ZONE 'Africa/Accra';

SELECT m.member_name,
       m.member_email
FROM member m
WHERE NOT EXISTS (
    SELECT 1
    FROM class_booking b
    JOIN class_session s ON s.class_session_id = b.class_session_id
    WHERE b.member_id = m.member_id
      AND s.class_datetime >= '2025-01-30'
      AND s.class_datetime <  '2025-03-01')
ORDER BY m.member_name;
