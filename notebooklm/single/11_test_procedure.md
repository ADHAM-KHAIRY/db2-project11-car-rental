# 11_test_procedure.sql

This file has 77 lines. Every line is numbered on the left.
A complete walkthrough must cover all 77 lines in order.

```sql
  1 | -- File 11 - Testing CREATE_RENTAL (part e)
  2 | -- Run as USER1   (USER2 may run it too: it has EXECUTE,
  3 | --                    then call USER1.CREATE_RENTAL(...) )
  4 | -- One successful call and one failing call PER RULE.
  5 | -- The procedure never commits; each block below commits or
  6 | -- rolls back itself.
  7 | 
  8 | SET SERVEROUTPUT ON
  9 | SET LINESIZE 200
 10 | 
 11 | PROMPT 1) SUCCESS : free car
 12 | BEGIN
 13 |   -- car 6 (Nissan Sunny, 250/day) has no rental at all
 14 |   CREATE_RENTAL(6, 1, DATE '2026-12-20', DATE '2026-12-24');  -- 4 days -> 1000
 15 |   COMMIT;
 16 |   DBMS_OUTPUT.PUT_LINE('OK - rental inserted and committed.');
 17 | END;
 18 | /
 19 | 
 20 | PROMPT 2) SUCCESS : CANCELLED rental never blocks
 21 | BEGIN
 22 |   -- car 5 has a CANCELLED rental 2026-11-12 .. 2026-11-14,
 23 |   -- so exactly the same period must be accepted
 24 |   CREATE_RENTAL(5, 2, DATE '2026-11-12', DATE '2026-11-14');  -- 2 days -> 3000
 25 |   COMMIT;
 26 |   DBMS_OUTPUT.PUT_LINE('OK - cancelled rental did not block the car.');
 27 | END;
 28 | /
 29 | 
 30 | PROMPT 3) FAIL -20003 : ReturnDate <= RentalDate
 31 | BEGIN
 32 |   CREATE_RENTAL(6, 1, DATE '2026-12-20', DATE '2026-12-20');
 33 |   COMMIT;
 34 | EXCEPTION
 35 |   WHEN OTHERS THEN
 36 |     ROLLBACK;
 37 |     DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
 38 | END;
 39 | /
 40 | 
 41 | PROMPT 4) FAIL -20001 : overlapping rental
 42 | BEGIN
 43 |   -- car 3 is ACTIVE from 2026-11-10 to 2026-11-15
 44 |   CREATE_RENTAL(3, 2, DATE '2026-11-12', DATE '2026-11-14');
 45 |   COMMIT;
 46 | EXCEPTION
 47 |   WHEN OTHERS THEN
 48 |     ROLLBACK;
 49 |     DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
 50 | END;
 51 | /
 52 | 
 53 | PROMPT 5) FAIL -20002 : car / customer missing
 54 | BEGIN
 55 |   CREATE_RENTAL(999, 1, DATE '2026-12-26', DATE '2026-12-28');
 56 |   COMMIT;
 57 | EXCEPTION
 58 |   WHEN OTHERS THEN
 59 |     ROLLBACK;
 60 |     DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
 61 | END;
 62 | /
 63 | 
 64 | BEGIN
 65 |   CREATE_RENTAL(6, 999, DATE '2026-12-26', DATE '2026-12-28');
 66 |   COMMIT;
 67 | EXCEPTION
 68 |   WHEN OTHERS THEN
 69 |     ROLLBACK;
 70 |     DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
 71 | END;
 72 | /
 73 | 
 74 | PROMPT RENTALS after the tests
 75 | COLUMN STATUS FORMAT A10
 76 | SELECT RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status
 77 | FROM   RENTALS ORDER BY RentalID;
```
