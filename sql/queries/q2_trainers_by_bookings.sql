-- Q2: trainers ranked by the number of bookings in their February sessions, trainers with none included.
SET search_path = akoma;
SET TIME ZONE 'Africa/Accra';

SELECT rank() OVER (ORDER BY count(b.booking_id) DESC) AS rank,
       t.trainer_name,
       count(b.booking_id)                             AS bookings
FROM trainer t
LEFT JOIN class_session s ON s.trainer_id = t.trainer_id
                         AND s.class_datetime >= '2025-02-01'
                         AND s.class_datetime <  '2025-03-01'
LEFT JOIN class_booking b ON b.class_session_id = s.class_session_id
GROUP BY t.trainer_id, t.trainer_name
ORDER BY rank, t.trainer_name;
