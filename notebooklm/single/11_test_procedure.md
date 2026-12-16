# 11_test_procedure.sql

This file has 76 lines. Every line is numbered on the left.
A complete walkthrough must cover all 76 lines in order.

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
