-- ============================================================
-- FILE 04 : STORED PROCEDURE CREATE_RENTAL      (part e)
-- RUN AS  : USER1
-- ------------------------------------------------------------
-- Rules:
--   -20003  p_return_date <= p_rental_date
--   -20001  a NON-CANCELLED rental of the same car overlaps
--           the requested dates
--   -20002  car or customer does not exist (extra validation,
--           added so that every condition is checked)
--   success -> INSERT with Status 'ACTIVE' and
--              Cost = CEIL(ReturnDate - RentalDate) * DailyRate
--   The procedure does NOT commit; the calling block does.
--   Overlap rule: existing.RentalDate < new.ReturnDate
--             AND existing.ReturnDate > new.RentalDate
-- ============================================================

SET SERVEROUTPUT ON
SET LINESIZE 200

CREATE OR REPLACE PROCEDURE CREATE_RENTAL (
  p_car_id      IN NUMBER,
  p_customer_id IN NUMBER,
  p_rental_date IN DATE,
  p_return_date IN DATE
)
IS
  v_rate      CARS.DailyRate%TYPE;
  v_days      NUMBER;
  v_cost      NUMBER;
  v_overlap   NUMBER;
  v_cust      NUMBER;
  v_rental_id RENTALS.RentalID%TYPE;
BEGIN
  -- 1) date order ------------------------------------------------
  IF p_return_date <= p_rental_date THEN
    RAISE_APPLICATION_ERROR(-20003,
      'Return date must be later than the rental date.');
  END IF;

  -- 2) the car must exist (we also need its DailyRate) -----------
  BEGIN
    SELECT DailyRate INTO v_rate
    FROM   CARS
    WHERE  CarID = p_car_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20002,
        'Car ' || p_car_id || ' does not exist.');
  END;

  -- 3) the customer must exist -----------------------------------
  SELECT COUNT(*) INTO v_cust
  FROM   CUSTOMERS
  WHERE  CustomerID = p_customer_id;

  IF v_cust = 0 THEN
    RAISE_APPLICATION_ERROR(-20002,
      'Customer ' || p_customer_id || ' does not exist.');
  END IF;

  -- 4) the car must be free for the whole period -----------------
  --    CANCELLED rentals never block a car.
  SELECT COUNT(*) INTO v_overlap
  FROM   RENTALS
  WHERE  CarID = p_car_id
  AND    Status <> 'CANCELLED'
  AND    RentalDate < p_return_date
  AND    ReturnDate > p_rental_date;

  IF v_overlap > 0 THEN
    RAISE_APPLICATION_ERROR(-20001,
      'Car ' || p_car_id || ' is already rented during the requested period.');
  END IF;

  -- 5) everything is valid -> insert -----------------------------
  v_days := CEIL(p_return_date - p_rental_date);   -- partial day = one day
  v_cost := v_days * v_rate;
  v_rental_id := SEQ_RENTAL.NEXTVAL;

  INSERT INTO RENTALS (RentalID, CarID, CustomerID,
                       RentalDate, ReturnDate, Cost, Status)
  VALUES (v_rental_id, p_car_id, p_customer_id,
          p_rental_date, p_return_date, v_cost, 'ACTIVE');

  DBMS_OUTPUT.PUT_LINE('Rental ' || v_rental_id || ' created: '
    || v_days || ' day(s) x ' || v_rate || ' = ' || v_cost);
END CREATE_RENTAL;
/

SHOW ERRORS

SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
FROM   USER_OBJECTS
WHERE  OBJECT_NAME = 'CREATE_RENTAL';
