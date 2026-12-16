# 04_user1_procedure.sql

This file has 92 lines. Every line is numbered on the left.
A complete walkthrough must cover all 92 lines in order.

```sql
  1 | -- File 04 - Stored procedure CREATE_RENTAL (part e)
  2 | -- Run as USER1
  3 | -- Rules:
  4 | --   -20003  p_return_date <= p_rental_date
  5 | --   -20001  a non-cancelled rental of the same car overlaps
  6 | --           the requested dates
  7 | --   -20002  car or customer does not exist (extra validation,
  8 | --           added so that every condition is checked)
  9 | --   success -> INSERT with Status 'ACTIVE' and
 10 | --              Cost = CEIL(ReturnDate - RentalDate) * DailyRate
 11 | --   The procedure does not commit; the calling block does.
 12 | --   Overlap rule: existing.RentalDate < new.ReturnDate
 13 | --             AND existing.ReturnDate > new.RentalDate
 14 | 
 15 | SET SERVEROUTPUT ON
 16 | SET LINESIZE 200
 17 | 
 18 | CREATE OR REPLACE PROCEDURE CREATE_RENTAL (
 19 |   p_car_id      IN NUMBER,
 20 |   p_customer_id IN NUMBER,
 21 |   p_rental_date IN DATE,
 22 |   p_return_date IN DATE
 23 | )
 24 | IS
 25 |   v_rate      CARS.DailyRate%TYPE;
 26 |   v_days      NUMBER;
 27 |   v_cost      NUMBER;
 28 |   v_overlap   NUMBER;
 29 |   v_cust      NUMBER;
 30 |   v_rental_id RENTALS.RentalID%TYPE;
 31 | BEGIN
 32 |   -- 1) date order
 33 |   IF p_return_date <= p_rental_date THEN
 34 |     RAISE_APPLICATION_ERROR(-20003,
 35 |       'Return date must be later than the rental date.');
 36 |   END IF;
 37 | 
 38 |   -- 2) the car must exist (we also need its DailyRate)
 39 |   BEGIN
 40 |     SELECT DailyRate INTO v_rate
 41 |     FROM   CARS
 42 |     WHERE  CarID = p_car_id;
 43 |   EXCEPTION
 44 |     WHEN NO_DATA_FOUND THEN
 45 |       RAISE_APPLICATION_ERROR(-20002,
 46 |         'Car ' || p_car_id || ' does not exist.');
 47 |   END;
 48 | 
 49 |   -- 3) the customer must exist
 50 |   SELECT COUNT(*) INTO v_cust
 51 |   FROM   CUSTOMERS
 52 |   WHERE  CustomerID = p_customer_id;
 53 | 
 54 |   IF v_cust = 0 THEN
 55 |     RAISE_APPLICATION_ERROR(-20002,
 56 |       'Customer ' || p_customer_id || ' does not exist.');
 57 |   END IF;
 58 | 
 59 |   -- 4) the car must be free for the whole period
 60 |   --    CANCELLED rentals never block a car.
 61 |   SELECT COUNT(*) INTO v_overlap
 62 |   FROM   RENTALS
 63 |   WHERE  CarID = p_car_id
 64 |   AND    Status <> 'CANCELLED'
 65 |   AND    RentalDate < p_return_date
 66 |   AND    ReturnDate > p_rental_date;
 67 | 
 68 |   IF v_overlap > 0 THEN
 69 |     RAISE_APPLICATION_ERROR(-20001,
 70 |       'Car ' || p_car_id || ' is already rented during the requested period.');
 71 |   END IF;
 72 | 
 73 |   -- 5) everything is valid -> insert
 74 |   v_days := CEIL(p_return_date - p_rental_date);   -- partial day = one day
 75 |   v_cost := v_days * v_rate;
 76 |   v_rental_id := SEQ_RENTAL.NEXTVAL;
 77 | 
 78 |   INSERT INTO RENTALS (RentalID, CarID, CustomerID,
 79 |                        RentalDate, ReturnDate, Cost, Status)
 80 |   VALUES (v_rental_id, p_car_id, p_customer_id,
 81 |           p_rental_date, p_return_date, v_cost, 'ACTIVE');
 82 | 
 83 |   DBMS_OUTPUT.PUT_LINE('Rental ' || v_rental_id || ' created: '
 84 |     || v_days || ' day(s) x ' || v_rate || ' = ' || v_cost);
 85 | END CREATE_RENTAL;
 86 | /
 87 | 
 88 | SHOW ERRORS
 89 | 
 90 | SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
 91 | FROM   USER_OBJECTS
 92 | WHERE  OBJECT_NAME = 'CREATE_RENTAL';
```
