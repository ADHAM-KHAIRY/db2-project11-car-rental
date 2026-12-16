# 08_user2_inserts.sql

This file has 63 lines. Every line is numbered on the left.
A complete walkthrough must cover all 63 lines in order.

```sql
  1 | -- File 08 - USER2 loads the transaction table (part a)
  2 | -- Run as USER2
  3 | -- CONNECT USER2/User2#123@localhost:1521/FREEPDB1
  4 | -- Six rows. Cost on each line is CEIL(ReturnDate - RentalDate) * DailyRate,
  5 | -- worked out in the comment above the row.
  6 | 
  7 | SET LINESIZE 200
  8 | SET PAGESIZE 100
  9 | 
 10 | -- Car 1 Toyota Corolla  300/day   4 days -> 1200
 11 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 12 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 1, 1, DATE '2026-11-01', DATE '2026-11-05', 1200.00, 'RETURNED');
 13 | 
 14 | -- Car 2 Hyundai Elantra 400/day   3 days -> 1200
 15 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 16 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 2, 2, DATE '2026-11-03', DATE '2026-11-06', 1200.00, 'RETURNED');
 17 | 
 18 | -- Car 3 Kia Sportage    600/day   5 days -> 3000   (still ACTIVE)
 19 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 20 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 3, 3, DATE '2026-11-10', DATE '2026-11-15', 3000.00, 'ACTIVE');
 21 | 
 22 | -- Car 5 Mercedes C200  1500/day   2 days -> 3000   (CANCELLED: must not block the car)
 23 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 24 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 5, 4, DATE '2026-11-12', DATE '2026-11-14', 3000.00, 'CANCELLED');
 25 | 
 26 | -- Car 4 Jeep Wrangler   850/day   5 days -> 4250   (still ACTIVE)
 27 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 28 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 4, 5, DATE '2026-11-20', DATE '2026-11-25', 4250.00, 'ACTIVE');
 29 | 
 30 | -- Car 1 again           300/day   2 days ->  600   (makes car 1 the most rented one)
 31 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 32 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 1, 6, DATE '2026-12-01', DATE '2026-12-03', 600.00, 'RETURNED');
 33 | 
 34 | COMMIT;
 35 | 
 36 | COLUMN STATUS FORMAT A10
 37 | SELECT RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status
 38 | FROM   USER1.RENTALS
 39 | ORDER  BY RentalID;
 40 | 
 41 | -- privileges USER2 received
 42 | COLUMN OWNER FORMAT A10
 43 | COLUMN TABLE_NAME FORMAT A20
 44 | COLUMN PRIVILEGE FORMAT A12
 45 | COLUMN GRANTOR FORMAT A10
 46 | 
 47 | PROMPT USER_TAB_PRIVS_RECD (what USER2 received)
 48 | SELECT OWNER, TABLE_NAME, GRANTOR, PRIVILEGE, GRANTABLE
 49 | FROM   USER_TAB_PRIVS_RECD
 50 | ORDER  BY TABLE_NAME, PRIVILEGE;
 51 | 
 52 | PROMPT GRANT OPTION demo: USER2 passes SELECT on CARS on
 53 | -- works only because SELECT on CARS was granted WITH GRANT OPTION
 54 | GRANT SELECT ON USER1.CARS TO MANAGER_USER;
 55 | 
 56 | PROMPT The re-granted privilege (grants whose GRANTOR is USER2)
 57 | -- Note: ALL_TAB_PRIVS names the owner column TABLE_SCHEMA (DBA_TAB_PRIVS uses OWNER)
 58 | COLUMN GRANTEE      FORMAT A14
 59 | COLUMN TABLE_SCHEMA FORMAT A12
 60 | COLUMN TABLE_NAME   FORMAT A14
 61 | SELECT GRANTEE, TABLE_SCHEMA, TABLE_NAME, PRIVILEGE, GRANTABLE
 62 | FROM   ALL_TAB_PRIVS
 63 | WHERE  GRANTOR = USER;
```
