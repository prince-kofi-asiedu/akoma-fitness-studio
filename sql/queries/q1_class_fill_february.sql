-- Q1: how full each February session was, as booked over capacity, including sessions nobody booked.
SET search_path = akoma;
SET TIME ZONE 'Africa/Accra';

SELECT ct.class_name,
       s.class_datetime,
       count(b.booking_id)                                      AS booked,
       s.class_capacity                                         AS capacity,
       round(100.0 * count(b.booking_id) / s.class_capacity, 1) AS fill_pct
FROM class_session s
JOIN class_type ct     ON ct.class_type_id = s.class_type_id
LEFT JOIN class_booking b ON b.class_session_id = s.class_session_id
WHERE s.class_datetime >= '2025-02-01'
  AND s.class_datetime <  '2025-03-01'
GROUP BY s.class_session_id, ct.class_name
ORDER BY s.class_datetime, ct.class_name;
