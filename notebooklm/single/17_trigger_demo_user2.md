# 17_trigger_demo_user2.sql

This file has 23 lines. Every line is numbered on the left.
A complete walkthrough must cover all 23 lines in order.

```sql
  1 | -- File 17 - Trigger demonstration, DML part (part k)
  2 | -- Run as USER2   (proves the trigger writes into USER1's log
  3 | --                    although USER2 has NO privilege on it)
  4 | --           CONNECT USER2/User2#456@localhost:1521/FREEPDB1
  5 | -- Then read the log with file 18 as USER1.
  6 | 
  7 | SET LINESIZE 200
  8 | SET PAGESIZE 100
  9 | 
 10 | -- 1. one new INSERT
 11 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 12 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 2, 3, DATE '2026-12-26', DATE '2026-12-29', 1200.00, 'ACTIVE');
 13 | 
 14 | -- 2. one UPDATE
 15 | UPDATE USER1.RENTALS
 16 | SET    Status = 'RETURNED'
 17 | WHERE  RentalID = 3;
 18 | 
 19 | COMMIT;
 20 | 
 21 | SELECT RentalID, CarID, CustomerID, Cost, Status
 22 | FROM   USER1.RENTALS
 23 | ORDER  BY RentalID;
```
