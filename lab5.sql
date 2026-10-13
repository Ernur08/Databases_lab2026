-- Task 1
ALTER TABLE passengers
    ADD CONSTRAINT chk_passenger_min_age_10
    CHECK (date_of_birth <= (CURRENT_DATE - INTERVAL '10 years')::date)
    NOT VALID;

-- Task 2
ALTER TABLE booking
    ADD CONSTRAINT chk_booking_price_range
    CHECK (ticket_price >= 0 AND ticket_price <= 50000)
    NOT VALID;

-- Task 3
ALTER TABLE baggage
    ADD CONSTRAINT chk_baggage_weight_1_23
    CHECK (weight_in_kg BETWEEN 1 AND 23)
    NOT VALID;

-- Task 4
ALTER TABLE airport
    ADD CONSTRAINT chk_airport_name_len
    CHECK (char_length(airport_name) >= 10)
    NOT VALID;

-- Task 5
ALTER TABLE airline        ADD CONSTRAINT uq_airline_name UNIQUE (airline_name);
ALTER TABLE airport        ADD CONSTRAINT uq_airport_name_city UNIQUE (airport_name, city);
ALTER TABLE passengers     ADD CONSTRAINT uq_passengers_passport UNIQUE (passport_number);
ALTER TABLE flights        ADD CONSTRAINT uq_flights_route_time UNIQUE (airline_id, departing_airport_id, arriving_airport_id, sch_departure_time);
ALTER TABLE booking        ADD CONSTRAINT uq_booking_passenger_flight_time UNIQUE (passenger_id, flight_id, created_at);
ALTER TABLE booking_flight ADD CONSTRAINT uq_booking_flight_pair UNIQUE (booking_id, flight_id);
ALTER TABLE boarding_pass  ADD CONSTRAINT uq_boarding_pass_booking_seat UNIQUE (booking_id, seat);
ALTER TABLE baggage        ADD CONSTRAINT uq_baggage_booking_weight_time UNIQUE (booking_id, weight_in_kg, created_at);
ALTER TABLE baggage_check  ADD CONSTRAINT uq_baggage_check_booking_passenger_time UNIQUE (booking_id, passenger_id, created_at);
ALTER TABLE security_check ADD CONSTRAINT uq_security_check_passenger_time UNIQUE (passenger_id, created_at);

-- Task 6
ALTER TABLE passengers
    ADD CONSTRAINT chk_passenger_age_by_gender
    CHECK (
        CASE
            WHEN LOWER(gender) IN ('male', 'm')
                THEN date_of_birth <= (CURRENT_DATE - INTERVAL '18 years')::date
            WHEN LOWER(gender) IN ('female', 'f')
                THEN date_of_birth <= (CURRENT_DATE - INTERVAL '19 years')::date
            ELSE TRUE
        END
    )
    NOT VALID;

-- Task 7
ALTER TABLE passengers
    ADD CONSTRAINT chk_passenger_age_by_country
    CHECK (
        CASE country_of_citizenship
            WHEN 'Kazakhstan' THEN date_of_birth <= (CURRENT_DATE - INTERVAL '18 years')::date
            WHEN 'France'     THEN date_of_birth <= (CURRENT_DATE - INTERVAL '17 years')::date
            ELSE                   date_of_birth <= (CURRENT_DATE - INTERVAL '19 years')::date
        END
    )
    NOT VALID;

-- Task 8
ALTER TABLE booking ADD COLUMN ticket_discount numeric(8,2);

UPDATE booking
SET ticket_discount = ROUND(
    ticket_price * CASE WHEN created_at >= TIMESTAMP '2024-01-01' THEN 0.05 ELSE 0.10 END, 2);

ALTER TABLE booking ALTER COLUMN ticket_discount SET NOT NULL;

ALTER TABLE booking
    ADD CONSTRAINT chk_ticket_discount
    CHECK (
        ticket_discount = ROUND(
            ticket_price * CASE WHEN created_at >= TIMESTAMP '2024-01-01' THEN 0.05 ELSE 0.10 END, 2)
    );

SELECT booking_id, ticket_price, created_at, ticket_discount
FROM booking
ORDER BY created_at DESC
LIMIT 10;

-- Task 9
ALTER TABLE booking ALTER COLUMN status SET DEFAULT 'Confirmed';

INSERT INTO booking (booking_id, flight_id, passenger_id, booking_platform,
                     created_at, updated_at, ticket_price, ticket_discount)
SELECT (SELECT COALESCE(MAX(booking_id), 0) + 1 FROM booking),
       (SELECT MIN(flight_id) FROM flights),
       (SELECT MIN(passenger_id) FROM passengers),
       'Website', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 20000.00, 1000.00;

SELECT booking_id, status, booking_platform, ticket_price, ticket_discount
FROM booking
ORDER BY booking_id DESC
LIMIT 1;

-- Task 10
DO $$
DECLARE
    t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['airline', 'airport', 'baggage_check', 'baggage',
                             'boarding_pass', 'booking_flight', 'booking',
                             'flights', 'passengers', 'security_check']
    LOOP
        EXECUTE format('ALTER TABLE %I ALTER COLUMN created_at SET DEFAULT CURRENT_DATE', t);
        EXECUTE format('ALTER TABLE %I ALTER COLUMN updated_at SET DEFAULT CURRENT_DATE', t);
    END LOOP;
END $$;

INSERT INTO airline (airline_id, airline_code, airline_name, airline_country)
SELECT COALESCE(MAX(airline_id), 0) + 1, 'TST', 'Test Airways', 'Kazakhstan'
FROM airline;

SELECT airline_id, airline_name, created_at, updated_at
FROM airline
ORDER BY airline_id DESC
LIMIT 1;
