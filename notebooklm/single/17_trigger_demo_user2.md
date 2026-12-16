# 17_trigger_demo_user2.sql

This file has 21 lines. Every line is numbered on the left.
A complete walkthrough must cover all 21 lines in order.

```sql
  1 | -- File 17 - Trigger demonstration, DML part (part k)
  2 | -- Run as USER2. The trigger writes into USER1's log even though USER2 holds
  3 | -- no privilege on it.
  4 | -- CONNECT USER2/User2#456@localhost:1521/FREEPDB1
  5 | -- Then read the log with file 18 as USER1.
  6 | 
  7 | SET LINESIZE 200
  8 | SET PAGESIZE 100
  9 | 
 10 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 11 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 2, 3, DATE '2026-12-26', DATE '2026-12-29', 1200.00, 'ACTIVE');
 12 | 
 13 | UPDATE USER1.RENTALS
 14 | SET    Status = 'RETURNED'
 15 | WHERE  RentalID = 3;
 16 | 
 17 | COMMIT;
 18 | 
 19 | SELECT RentalID, CarID, CustomerID, Cost, Status
 20 | FROM   USER1.RENTALS
 21 | ORDER  BY RentalID;
```
