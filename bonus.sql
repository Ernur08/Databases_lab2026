-- Bonus Task: Baggage Check Update Trigger (PostgreSQL)

-- 0. (Optional) Table used for the demo.
--    If baggage_check already exists in your database, this is skipped.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS baggage_check (
    baggage_check_id SERIAL PRIMARY KEY,
    check_result     VARCHAR(50) NOT NULL,
    booking_id       INT,
    passenger_id     INT,
    created_at       DATE DEFAULT CURRENT_DATE,
    update_at        DATE DEFAULT CURRENT_DATE
);

-- Sample data (only for the demo): old update_at dates,
-- so it is easy to see that the trigger changes them.
INSERT INTO baggage_check (check_result, booking_id, passenger_id, created_at, update_at)
VALUES ('pending',   1, 1, '2024-01-10', '2024-01-10'),
       ('pending',   2, 2, '2024-01-11', '2024-01-11'),
       ('checked',   3, 3, '2024-01-12', '2024-01-12'),
       ('pending',   4, 4, '2024-01-13', '2024-01-13');


-- ---------------------------------------------------------------------
-- 1. Trigger function
--    Sets NEW.update_at to the current date before the row is saved.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION set_baggage_check_update_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.update_at := CURRENT_DATE;
    RETURN NEW;
END;
$$;


-- ---------------------------------------------------------------------
-- 2. BEFORE UPDATE trigger, executed FOR EACH ROW
-- ---------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_baggage_check_update_at ON baggage_check;

CREATE TRIGGER trg_baggage_check_update_at
BEFORE UPDATE ON baggage_check
FOR EACH ROW
EXECUTE FUNCTION set_baggage_check_update_at();


-- ---------------------------------------------------------------------
-- 3. Test: change check_result of ONE baggage record
-- ---------------------------------------------------------------------

-- Before the update
SELECT baggage_check_id, check_result, update_at
FROM baggage_check
WHERE baggage_check_id = 1;

-- update_at is NOT mentioned in the UPDATE statement
UPDATE baggage_check
SET check_result = 'checked'
WHERE baggage_check_id = 1;

-- After the update: update_at = today's date
SELECT baggage_check_id, check_result, update_at
FROM baggage_check
WHERE baggage_check_id = 1;


-- ---------------------------------------------------------------------
-- 4. Test: update MULTIPLE records in one SQL statement
--    The trigger runs once for every updated row.
-- ---------------------------------------------------------------------

-- Before the update
SELECT baggage_check_id, check_result, update_at
FROM baggage_check
WHERE baggage_check_id IN (2, 3, 4)
ORDER BY baggage_check_id;

UPDATE baggage_check
SET check_result = 'rejected'
WHERE baggage_check_id IN (2, 3, 4);

-- After the update: every one of the 3 rows has update_at = today
SELECT baggage_check_id, check_result, update_at
FROM baggage_check
WHERE baggage_check_id IN (2, 3, 4)
ORDER BY baggage_check_id;


-- ---------------------------------------------------------------------
-- 5. Verification query
--    Should return the number of updated rows (4)
--    whose update_at is today's date.
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS rows_updated_today
FROM baggage_check
WHERE update_at = CURRENT_DATE;

-- Check that the trigger exists
SELECT trigger_name, action_timing, event_manipulation, action_orientation
FROM information_schema.triggers
WHERE event_object_table = 'baggage_check';
