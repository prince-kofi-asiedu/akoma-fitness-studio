-- Q4: every booking Kwame Owusu made, with the class, its time, the plan recorded when he booked and that plan's price and billing on the booking date.
SET search_path = akoma;
SET TIME ZONE 'Africa/Accra';

SELECT b.booking_id,
       ct.class_name,
       s.class_datetime,
       p.plan_name AS plan_at_booking,
       -- no history means the price never changed; history only after the booking means it went unrecorded
       coalesce(ph.price_ghs,
                CASE WHEN NOT EXISTS (SELECT 1 FROM plan_history h WHERE h.plan_id = b.plan_id)
                     THEN p.price_ghs END) AS price_at_booking,
       coalesce(ph.billing,
                CASE WHEN NOT EXISTS (SELECT 1 FROM plan_history h WHERE h.plan_id = b.plan_id)
                     THEN p.billing END)   AS billing_at_booking
FROM class_booking b
JOIN member m         ON m.member_id = b.member_id
JOIN class_session s  ON s.class_session_id = b.class_session_id
JOIN class_type ct    ON ct.class_type_id = s.class_type_id
JOIN plan p           ON p.plan_id = b.plan_id
LEFT JOIN LATERAL (
    SELECT h.price_ghs, h.billing
    FROM plan_history h
    WHERE h.plan_id = b.plan_id
      AND h.changed_on <= coalesce(b.booked_at, s.class_datetime)::date
    ORDER BY h.changed_on DESC
    LIMIT 1) ph ON true
WHERE m.member_email = 'kwame.o@example.com'
ORDER BY s.class_datetime;
