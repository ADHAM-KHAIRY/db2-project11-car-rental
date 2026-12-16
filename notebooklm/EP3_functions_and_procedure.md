# Project 11 - Car Rental System: EP3 functions and procedure

Scripts with line numbers on the left of each line.


## 03_user1_functions.sql

```sql
  1 | -- File 03 - The three functions (part d)
  2 | -- Run as USER1
  3 | -- Rules applied: averages / totals return NUMBER and return 0
  4 | -- when no row matches (NVL); CANCELLED rentals are ignored.
  5 | 
  6 | SET SERVEROUTPUT ON
  7 | SET LINESIZE 200
  8 | 
  9 | -- d.1  Average Rental Cost for a given Car Category
 10 | CREATE OR REPLACE FUNCTION FN_AVG_RENTAL_COST (p_category IN VARCHAR2)
 11 | RETURN NUMBER
 12 | IS
 13 |   v_avg NUMBER;
 14 | BEGIN
 15 |   SELECT NVL(AVG(r.Cost), 0)
 16 |   INTO   v_avg
 17 |   FROM   RENTALS r
 18 |          JOIN CARS c ON c.CarID = r.CarID
 19 |   WHERE  UPPER(c.Category) = UPPER(TRIM(p_category))
 20 |   AND    r.Status <> 'CANCELLED';
 21 | 
 22 |   RETURN ROUND(v_avg, 2);
 23 | END FN_AVG_RENTAL_COST;
 24 | /
 25 | 
 26 | -- d.2  Total rental cost for a given Customer
 27 | CREATE OR REPLACE FUNCTION FN_TOTAL_CUSTOMER_COST (p_customer_id IN NUMBER)
 28 | RETURN NUMBER
 29 | IS
 30 |   v_total NUMBER;
 31 | BEGIN
 32 |   SELECT NVL(SUM(r.Cost), 0)
 33 |   INTO   v_total
 34 |   FROM   RENTALS r
 35 |   WHERE  r.CustomerID = p_customer_id
 36 |   AND    r.Status <> 'CANCELLED';
 37 | 
 38 |   RETURN ROUND(v_total, 2);
 39 | END FN_TOTAL_CUSTOMER_COST;
 40 | /
 41 | 
 42 | -- d.3  Most rented car, returning its Model; ties broken by the smallest CarID
 43 | CREATE OR REPLACE FUNCTION FN_MOST_RENTED_CAR
 44 | RETURN VARCHAR2
 45 | IS
 46 |   v_model CARS.Model%TYPE;
 47 | BEGIN
 48 |   SELECT Model
 49 |   INTO   v_model
 50 |   FROM ( SELECT c.CarID, c.Model, COUNT(*) AS Rentals_Count
 51 |          FROM   CARS c
 52 |                 JOIN RENTALS r ON r.CarID = c.CarID
 53 |          WHERE  r.Status <> 'CANCELLED'
 54 |          GROUP  BY c.CarID, c.Model
 55 |          ORDER  BY COUNT(*) DESC, c.CarID ASC )
 56 |   WHERE ROWNUM = 1;
 57 | 
 58 |   RETURN v_model;
 59 | EXCEPTION
 60 |   WHEN NO_DATA_FOUND THEN
 61 |     RETURN NULL;          -- no rental in the table at all
 62 | END FN_MOST_RENTED_CAR;
 63 | /
 64 | 
 65 | SHOW ERRORS
 66 | 
 67 | PROMPT Compiled objects
 68 | COLUMN OBJECT_NAME FORMAT A28
 69 | SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
 70 | FROM   USER_OBJECTS
 71 | WHERE  OBJECT_TYPE = 'FUNCTION'
 72 | ORDER  BY OBJECT_NAME;
```


## 10_test_functions.sql

```sql
  1 | -- File 10 - Testing the three functions (part d)
  2 | -- Run as USER1
  3 | SET LINESIZE 200
  4 | SET PAGESIZE 100
  5 | SET SERVEROUTPUT ON
  6 | 
  7 | -- d.1  Average Rental Cost per Car Category
  8 | PROMPT FN_AVG_RENTAL_COST
  9 | SELECT FN_AVG_RENTAL_COST('SUV')     AS AVG_SUV,
 10 |        FN_AVG_RENTAL_COST('ECONOMY') AS AVG_ECONOMY,
 11 |        FN_AVG_RENTAL_COST('LUXURY')  AS AVG_LUXURY,   -- 0: only rental is CANCELLED
 12 |        FN_AVG_RENTAL_COST('TRUCK')   AS AVG_UNKNOWN   -- 0: no such category
 13 | FROM   DUAL;
 14 | 
 15 | -- d.2  Total rental cost per Customer
 16 | PROMPT FN_TOTAL_CUSTOMER_COST
 17 | SELECT FN_TOTAL_CUSTOMER_COST(1) AS CUST_1,
 18 |        FN_TOTAL_CUSTOMER_COST(3) AS CUST_3,
 19 |        FN_TOTAL_CUSTOMER_COST(4) AS CUST_4,   -- 0: his rental is CANCELLED
 20 |        FN_TOTAL_CUSTOMER_COST(99) AS CUST_99  -- 0: customer does not exist
 21 | FROM   DUAL;
 22 | 
 23 | -- same function over every customer
 24 | COLUMN NAME FORMAT A18
 25 | SELECT c.CustomerID, c.Name, FN_TOTAL_CUSTOMER_COST(c.CustomerID) AS TOTAL_SPENT
 26 | FROM   CUSTOMERS c
 27 | ORDER  BY c.CustomerID;
 28 | 
 29 | -- d.3  Most rented Car
 30 | PROMPT FN_MOST_RENTED_CAR
 31 | SELECT FN_MOST_RENTED_CAR AS MOST_RENTED_MODEL FROM DUAL;
```


## 04_user1_procedure.sql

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


## 11_test_procedure.sql

```sql
  1 | -- File 11 - Testing CREATE_RENTAL (part e)
  2 | -- Run as USER1. USER2 can run it too through USER1.CREATE_RENTAL(...).
  3 | -- One successful call and one failing call PER RULE.
  4 | -- The procedure never commits; each block below commits or
  5 | -- rolls back itself.
  6 | 
  7 | SET SERVEROUTPUT ON
  8 | SET LINESIZE 200
  9 | 
 10 | PROMPT 1) SUCCESS : free car
 11 | BEGIN
 12 |   -- car 6 (Nissan Sunny, 250/day) has no rental at all
 13 |   CREATE_RENTAL(6, 1, DATE '2026-12-20', DATE '2026-12-24');  -- 4 days -> 1000
 14 |   COMMIT;
 15 |   DBMS_OUTPUT.PUT_LINE('OK - rental inserted and committed.');
 16 | END;
 17 | /
 18 | 
 19 | PROMPT 2) SUCCESS : CANCELLED rental never blocks
 20 | BEGIN
 21 |   -- car 5 has a CANCELLED rental 2026-11-12 .. 2026-11-14,
 22 |   -- so exactly the same period must be accepted
 23 |   CREATE_RENTAL(5, 2, DATE '2026-11-12', DATE '2026-11-14');  -- 2 days -> 3000
 24 |   COMMIT;
 25 |   DBMS_OUTPUT.PUT_LINE('OK - cancelled rental did not block the car.');
 26 | END;
 27 | /
 28 | 
 29 | PROMPT 3) FAIL -20003 : ReturnDate <= RentalDate
 30 | BEGIN
 31 |   CREATE_RENTAL(6, 1, DATE '2026-12-20', DATE '2026-12-20');
 32 |   COMMIT;
 33 | EXCEPTION
 34 |   WHEN OTHERS THEN
 35 |     ROLLBACK;
 36 |     DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
 37 | END;
 38 | /
 39 | 
 40 | PROMPT 4) FAIL -20001 : overlapping rental
 41 | BEGIN
 42 |   -- car 3 is ACTIVE from 2026-11-10 to 2026-11-15
 43 |   CREATE_RENTAL(3, 2, DATE '2026-11-12', DATE '2026-11-14');
 44 |   COMMIT;
 45 | EXCEPTION
 46 |   WHEN OTHERS THEN
 47 |     ROLLBACK;
 48 |     DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
 49 | END;
 50 | /
 51 | 
 52 | PROMPT 5) FAIL -20002 : car / customer missing
 53 | BEGIN
 54 |   CREATE_RENTAL(999, 1, DATE '2026-12-26', DATE '2026-12-28');
 55 |   COMMIT;
 56 | EXCEPTION
 57 |   WHEN OTHERS THEN
 58 |     ROLLBACK;
 59 |     DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
 60 | END;
 61 | /
 62 | 
 63 | BEGIN
 64 |   CREATE_RENTAL(6, 999, DATE '2026-12-26', DATE '2026-12-28');
 65 |   COMMIT;
 66 | EXCEPTION
 67 |   WHEN OTHERS THEN
 68 |     ROLLBACK;
 69 |     DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
 70 | END;
 71 | /
 72 | 
 73 | PROMPT RENTALS after the tests
 74 | COLUMN STATUS FORMAT A10
 75 | SELECT RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status
 76 | FROM   RENTALS ORDER BY RentalID;
```
