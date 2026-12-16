# 03_user1_functions.sql

This file has 73 lines. Every line is numbered on the left.
A complete walkthrough must cover all 73 lines in order.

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
 42 | -- d.3  Most rented Car : returns its Model
 43 | --          ties are broken by the smallest CarID
 44 | CREATE OR REPLACE FUNCTION FN_MOST_RENTED_CAR
 45 | RETURN VARCHAR2
 46 | IS
 47 |   v_model CARS.Model%TYPE;
 48 | BEGIN
 49 |   SELECT Model
 50 |   INTO   v_model
 51 |   FROM ( SELECT c.CarID, c.Model, COUNT(*) AS Rentals_Count
 52 |          FROM   CARS c
 53 |                 JOIN RENTALS r ON r.CarID = c.CarID
 54 |          WHERE  r.Status <> 'CANCELLED'
 55 |          GROUP  BY c.CarID, c.Model
 56 |          ORDER  BY COUNT(*) DESC, c.CarID ASC )
 57 |   WHERE ROWNUM = 1;
 58 | 
 59 |   RETURN v_model;
 60 | EXCEPTION
 61 |   WHEN NO_DATA_FOUND THEN
 62 |     RETURN NULL;          -- no rental in the table at all
 63 | END FN_MOST_RENTED_CAR;
 64 | /
 65 | 
 66 | SHOW ERRORS
 67 | 
 68 | PROMPT Compiled objects
 69 | COLUMN OBJECT_NAME FORMAT A28
 70 | SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
 71 | FROM   USER_OBJECTS
 72 | WHERE  OBJECT_TYPE = 'FUNCTION'
 73 | ORDER  BY OBJECT_NAME;
```
