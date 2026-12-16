# 08_user2_inserts.sql

This file has 66 lines. Every line is numbered on the left.
A complete walkthrough must cover all 66 lines in order.

```sql
  1 | -- File 08 - USER2 loads the transaction table (part a)
  2 | -- Run as USER2
  3 | --           CONNECT USER2/User2#123@localhost:1521/FREEPDB1
  4 | -- 6 valid rows. Every row satisfies ReturnDate > RentalDate,
  5 | -- Cost = CEIL(ReturnDate - RentalDate) * DailyRate and points to
  6 | -- existing CARS / CUSTOMERS rows.
  7 | -- Direct INSERTs do NOT have to keep any counter in step; only
  8 | -- the stored procedure computes Cost by itself.
  9 | 
 10 | SET LINESIZE 200
 11 | SET PAGESIZE 100
 12 | 
 13 | -- Car 1 Toyota Corolla  300/day   4 days -> 1200
 14 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 15 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 1, 1, DATE '2026-11-01', DATE '2026-11-05', 1200.00, 'RETURNED');
 16 | 
 17 | -- Car 2 Hyundai Elantra 400/day   3 days -> 1200
 18 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 19 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 2, 2, DATE '2026-11-03', DATE '2026-11-06', 1200.00, 'RETURNED');
 20 | 
 21 | -- Car 3 Kia Sportage    600/day   5 days -> 3000   (still ACTIVE)
 22 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 23 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 3, 3, DATE '2026-11-10', DATE '2026-11-15', 3000.00, 'ACTIVE');
 24 | 
 25 | -- Car 5 Mercedes C200  1500/day   2 days -> 3000   (CANCELLED: must not block the car)
 26 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 27 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 5, 4, DATE '2026-11-12', DATE '2026-11-14', 3000.00, 'CANCELLED');
 28 | 
 29 | -- Car 4 Jeep Wrangler   850/day   5 days -> 4250   (still ACTIVE)
 30 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 31 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 4, 5, DATE '2026-11-20', DATE '2026-11-25', 4250.00, 'ACTIVE');
 32 | 
 33 | -- Car 1 again           300/day   2 days ->  600   (makes car 1 the most rented one)
 34 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 35 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 1, 6, DATE '2026-12-01', DATE '2026-12-03', 600.00, 'RETURNED');
 36 | 
 37 | COMMIT;
 38 | 
 39 | COLUMN STATUS FORMAT A10
 40 | SELECT RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status
 41 | FROM   USER1.RENTALS
 42 | ORDER  BY RentalID;
 43 | 
 44 | -- privileges USER2 received
 45 | COLUMN OWNER FORMAT A10
 46 | COLUMN TABLE_NAME FORMAT A20
 47 | COLUMN PRIVILEGE FORMAT A12
 48 | COLUMN GRANTOR FORMAT A10
 49 | 
 50 | PROMPT USER_TAB_PRIVS_RECD (what USER2 received)
 51 | SELECT OWNER, TABLE_NAME, GRANTOR, PRIVILEGE, GRANTABLE
 52 | FROM   USER_TAB_PRIVS_RECD
 53 | ORDER  BY TABLE_NAME, PRIVILEGE;
 54 | 
 55 | PROMPT GRANT OPTION demo: USER2 passes SELECT on CARS on
 56 | -- works only because SELECT on CARS was granted WITH GRANT OPTION
 57 | GRANT SELECT ON USER1.CARS TO MANAGER_USER;
 58 | 
 59 | PROMPT The re-granted privilege (grants whose GRANTOR is USER2)
 60 | -- Note: ALL_TAB_PRIVS names the owner column TABLE_SCHEMA (DBA_TAB_PRIVS uses OWNER)
 61 | COLUMN GRANTEE      FORMAT A14
 62 | COLUMN TABLE_SCHEMA FORMAT A12
 63 | COLUMN TABLE_NAME   FORMAT A14
 64 | SELECT GRANTEE, TABLE_SCHEMA, TABLE_NAME, PRIVILEGE, GRANTABLE
 65 | FROM   ALL_TAB_PRIVS
 66 | WHERE  GRANTOR = USER;
```
