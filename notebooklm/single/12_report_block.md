# 12_report_block.sql

This file has 65 lines. Every line is numbered on the left.
A complete walkthrough must cover all 65 lines in order.

```sql
  1 | -- File 12 - Report block (part f)
  2 | -- Run as USER1
  3 | -- Cursor FOR LOOP over one joined query, DBMS_OUTPUT.PUT_LINE
  4 | -- for every record, IF / ELSIF / ELSE for the status label:
  5 | --   ACTIVE -> 'On rent', RETURNED -> 'Returned',
  6 | --   CANCELLED -> 'Cancelled'
  7 | 
  8 | SET SERVEROUTPUT ON SIZE UNLIMITED
  9 | SET LINESIZE 200
 10 | 
 11 | DECLARE
 12 |   v_label   VARCHAR2(20);
 13 |   v_count   PLS_INTEGER := 0;
 14 |   v_revenue NUMBER := 0;
 15 | BEGIN
 16 |   DBMS_OUTPUT.PUT_LINE(RPAD('-', 106, '-'));
 17 |   DBMS_OUTPUT.PUT_LINE(
 18 |        RPAD('CUSTOMER', 18) || RPAD('CAR MODEL', 18) || RPAD('CATEGORY', 10)
 19 |     || RPAD('RENTAL', 12)   || RPAD('RETURN', 12)
 20 |     || LPAD('COST', 12)     || '  ' || 'STATUS');
 21 |   DBMS_OUTPUT.PUT_LINE(RPAD('-', 106, '-'));
 22 | 
 23 |   FOR rec IN (
 24 |       SELECT cu.Name        AS customer_name,
 25 |              ca.Model       AS car_model,
 26 |              ca.Category    AS car_category,
 27 |              r.RentalDate,
 28 |              r.ReturnDate,
 29 |              r.Cost,
 30 |              r.Status
 31 |       FROM   RENTALS   r
 32 |              JOIN CARS      ca ON ca.CarID      = r.CarID
 33 |              JOIN CUSTOMERS cu ON cu.CustomerID = r.CustomerID
 34 |       ORDER  BY r.RentalID )
 35 |   LOOP
 36 |     IF rec.Status = 'ACTIVE' THEN
 37 |       v_label := 'On rent';
 38 |     ELSIF rec.Status = 'RETURNED' THEN
 39 |       v_label := 'Returned';
 40 |     ELSIF rec.Status = 'CANCELLED' THEN
 41 |       v_label := 'Cancelled';
 42 |     ELSE
 43 |       v_label := 'Unknown';
 44 |     END IF;
 45 | 
 46 |     DBMS_OUTPUT.PUT_LINE(
 47 |          RPAD(rec.customer_name, 18)
 48 |       || RPAD(rec.car_model, 18)
 49 |       || RPAD(rec.car_category, 10)
 50 |       || RPAD(TO_CHAR(rec.RentalDate, 'DD-MON-YY'), 12)
 51 |       || RPAD(TO_CHAR(rec.ReturnDate, 'DD-MON-YY'), 12)
 52 |       || LPAD(TO_CHAR(rec.Cost, '99999990.99'), 12)
 53 |       || '  ' || v_label);
 54 | 
 55 |     v_count := v_count + 1;
 56 |     IF rec.Status <> 'CANCELLED' THEN
 57 |       v_revenue := v_revenue + rec.Cost;
 58 |     END IF;
 59 |   END LOOP;
 60 | 
 61 |   DBMS_OUTPUT.PUT_LINE(RPAD('-', 106, '-'));
 62 |   DBMS_OUTPUT.PUT_LINE('Rentals listed : ' || v_count);
 63 |   DBMS_OUTPUT.PUT_LINE('Revenue (cancelled excluded) : ' || TO_CHAR(v_revenue, '99999990.99'));
 64 | END;
 65 | /
```
