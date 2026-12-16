# 07_user1_grants.sql

This file has 45 lines. Every line is numbered on the left.
A complete walkthrough must cover all 45 lines in order.

```sql
  1 | -- File 07 - Object privileges USER1 to USER2 (part a)
  2 | -- Run as USER1
  3 | SET LINESIZE 200
  4 | SET PAGESIZE 100
  5 | 
  6 | -- SELECT on every project table.
  7 | -- SELECT on the reference table CARS is given WITH GRANT OPTION
  8 | -- (at least one object privilege must carry it).
  9 | GRANT SELECT ON CARS      TO USER2 WITH GRANT OPTION;
 10 | GRANT SELECT ON CUSTOMERS TO USER2;
 11 | GRANT SELECT ON RENTALS   TO USER2;
 12 | 
 13 | -- INSERT + UPDATE on the transaction table (data entry, part i)
 14 | GRANT INSERT, UPDATE ON RENTALS TO USER2;
 15 | 
 16 | -- UPDATE on the reference table CARS -> needed for the deadlock (part j)
 17 | GRANT UPDATE ON CARS TO USER2;
 18 | 
 19 | -- EXECUTE on the stored procedure
 20 | GRANT EXECUTE ON CREATE_RENTAL TO USER2;
 21 | 
 22 | -- SELECT on the sequence so USER2 can generate RentalID values
 23 | -- for its own direct INSERTs (addition, explained).
 24 | GRANT SELECT ON SEQ_RENTAL TO USER2;
 25 | 
 26 | -- The views are handy for USER2 as well (optional)
 27 | GRANT SELECT ON V_RENTALS_DETAILS TO USER2;
 28 | GRANT SELECT ON V_RENTALS_SUMMARY TO USER2;
 29 | 
 30 | -- Note: no privilege is granted on RENTALS_LOG. The trigger is
 31 | --       owned by USER1 and runs with its owner's rights.
 32 | 
 33 | -- data dictionary proof
 34 | COLUMN GRANTEE   FORMAT A10
 35 | COLUMN TABLE_NAME FORMAT A20
 36 | COLUMN PRIVILEGE FORMAT A12
 37 | COLUMN GRANTOR   FORMAT A10
 38 | 
 39 | PROMPT Privileges USER1 has GRANTED (USER_TAB_PRIVS_MADE)
 40 | SELECT GRANTEE, TABLE_NAME, PRIVILEGE, GRANTABLE
 41 | FROM   USER_TAB_PRIVS_MADE
 42 | ORDER  BY TABLE_NAME, PRIVILEGE;
 43 | 
 44 | PROMPT System privileges of USER1 (USER_SYS_PRIVS)
 45 | SELECT PRIVILEGE, ADMIN_OPTION FROM USER_SYS_PRIVS ORDER BY PRIVILEGE;
```
