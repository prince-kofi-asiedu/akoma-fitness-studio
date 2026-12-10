-- Q3: members with no class booked from 30 Jan to 28 Feb 2025 (the last 30 days), including members who never booked.
SET search_path = akoma;
SET TIME ZONE 'Africa/Accra';

SELECT m.member_name,
       m.member_email,
       max(s.class_datetime) AS last_class   -- NULL means never booked
FROM member m
LEFT JOIN class_booking b ON b.member_id = m.member_id
LEFT JOIN class_session s ON s.class_session_id = b.class_session_id
GROUP BY m.member_id, m.member_name, m.member_email
HAVING count(*) FILTER (WHERE s.class_datetime >= '2025-01-30'
                          AND s.class_datetime <  '2025-03-01') = 0
ORDER BY last_class NULLS FIRST, m.member_name;
