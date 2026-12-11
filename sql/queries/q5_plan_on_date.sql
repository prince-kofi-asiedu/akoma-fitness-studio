-- Q5: the plan Yaa Boateng was on on 2025-02-01, read from her plan changes around that date.
SET search_path = akoma;
SET TIME ZONE 'Africa/Accra';

SELECT m.member_name,
       DATE '2025-02-01' AS on_date,
       p.plan_name
FROM member m
JOIN plan p ON p.plan_id = coalesce(
    -- the latest change on or before the date says what she moved to
    (SELECT c.new_plan FROM member_plan_changes c
      WHERE c.member_id = m.member_id AND c.changed_on <= DATE '2025-02-01'
      ORDER BY c.changed_on DESC LIMIT 1),
    -- otherwise the first change after it says what she was on before
    (SELECT c.old_plan FROM member_plan_changes c
      WHERE c.member_id = m.member_id AND c.changed_on > DATE '2025-02-01'
      ORDER BY c.changed_on ASC LIMIT 1),
    -- no change on record: she has always been on her current plan
    m.current_plan)
WHERE m.member_email = 'yaa.b@example.com';
