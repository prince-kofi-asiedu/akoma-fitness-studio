-- Q4: every booking Kwame Owusu made, with the class, its time, and the plan and price recorded when he booked (today's price, as plan_history is empty).
SET search_path = akoma;
SET TIME ZONE 'Africa/Accra';

SELECT b.booking_id,
       ct.class_name,
       s.class_datetime,
       p.plan_name AS plan_at_booking,
       p.price_ghs,
       p.billing
FROM class_booking b
JOIN member m         ON m.member_id = b.member_id
JOIN class_session s  ON s.class_session_id = b.class_session_id
JOIN class_type ct    ON ct.class_type_id = s.class_type_id
JOIN plan p           ON p.plan_id = b.plan_id
WHERE m.member_email = 'kwame.o@example.com'
ORDER BY s.class_datetime;
