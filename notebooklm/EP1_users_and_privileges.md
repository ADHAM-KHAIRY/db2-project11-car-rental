# Project 11 - Car Rental System: EP1 users and privileges

Scripts with line numbers on the left of each line.


## reset_all.sql

```sql
  1 | -- reset_all.sql - drop everything the project creates
  2 | -- Run as SYS before file 00 when you want to rebuild from scratch.
  3 | -- Dropping the users cascades to every table, sequence, view, function,
  4 | -- procedure and trigger they own, so nothing else needs dropping.
  5 | -- On a database that has never run the project these four statements raise
  6 | -- ORA-01918 / ORA-01919, which is the only time this script reports anything.
  7 | 
  8 | DROP USER USER2 CASCADE;
  9 | DROP USER USER1 CASCADE;
 10 | DROP USER MANAGER_USER CASCADE;
 11 | DROP ROLE MANAGER_ROLE;
```


## 00_dba_setup.sql

```sql
  1 | -- PROJECT 11 : CAR RENTAL SYSTEM
  2 | -- File 00 - DBA setup (part a)
  3 | -- Run as SYS or SYSTEM, connected to the PDB, not CDB$ROOT:
  4 | -- sqlplus sys/<pwd>@localhost:1521/FREEPDB1 as sysdba
  5 | -- If you must work in CDB$ROOT, prefix every user / role name with C##.
  6 | -- Rebuilding? Run reset_all.sql first.
  7 | 
  8 | SET SERVEROUTPUT ON
  9 | SET LINESIZE 200
 10 | SET PAGESIZE 100
 11 | 
 12 | SHOW CON_NAME
 13 | 
 14 | CREATE ROLE MANAGER_ROLE;
 15 | 
 16 | GRANT CREATE SESSION      TO MANAGER_ROLE;
 17 | GRANT CREATE USER         TO MANAGER_ROLE;
 18 | GRANT ALTER USER          TO MANAGER_ROLE;
 19 | GRANT GRANT ANY PRIVILEGE TO MANAGER_ROLE;
 20 | GRANT SELECT ON SYS.V_$SESSION TO MANAGER_ROLE;
 21 | 
 22 | CREATE USER MANAGER_USER IDENTIFIED BY Manager#123
 23 |   DEFAULT TABLESPACE USERS
 24 |   TEMPORARY TABLESPACE TEMP;
 25 | 
 26 | ALTER USER MANAGER_USER QUOTA UNLIMITED ON USERS;
 27 | 
 28 | -- The Manager gets everything through the role; it only runs plain SQL.
 29 | GRANT MANAGER_ROLE TO MANAGER_USER;
 30 | 
 31 | -- Added so the Manager can read the DBA_* views it must verify the grants in.
 32 | GRANT SELECT_CATALOG_ROLE TO MANAGER_USER;
 33 | 
 34 | -- data dictionary proof (part a)
 35 | COLUMN GRANTEE   FORMAT A18
 36 | COLUMN PRIVILEGE FORMAT A28
 37 | COLUMN OWNER     FORMAT A12
 38 | COLUMN TABLE_NAME FORMAT A14
 39 | 
 40 | PROMPT System privileges of MANAGER_ROLE (DBA_SYS_PRIVS)
 41 | SELECT GRANTEE, PRIVILEGE, ADMIN_OPTION
 42 | FROM   DBA_SYS_PRIVS
 43 | WHERE  GRANTEE = 'MANAGER_ROLE'
 44 | ORDER  BY PRIVILEGE;
 45 | 
 46 | PROMPT Role granted to the Manager (DBA_ROLE_PRIVS)
 47 | SELECT GRANTEE, GRANTED_ROLE, ADMIN_OPTION, DEFAULT_ROLE
 48 | FROM   DBA_ROLE_PRIVS
 49 | WHERE  GRANTEE = 'MANAGER_USER';
 50 | 
 51 | PROMPT Object privilege held by the role (DBA_TAB_PRIVS)
 52 | SELECT GRANTEE, OWNER, TABLE_NAME, PRIVILEGE
 53 | FROM   DBA_TAB_PRIVS
 54 | WHERE  GRANTEE = 'MANAGER_ROLE';
```


## 01_manager_setup.sql

```sql
  1 | -- File 01 - Manager creates USER1 and USER2 (part a)
  2 | -- Run as MANAGER_USER
  3 | -- CONNECT MANAGER_USER/Manager#123@localhost:1521/FREEPDB1
  4 | 
  5 | SET SERVEROUTPUT ON
  6 | SET LINESIZE 200
  7 | SET PAGESIZE 100
  8 | 
  9 | CREATE USER USER1 IDENTIFIED BY User1#123
 10 |   DEFAULT TABLESPACE USERS
 11 |   TEMPORARY TABLESPACE TEMP;
 12 | 
 13 | CREATE USER USER2 IDENTIFIED BY User2#123
 14 |   DEFAULT TABLESPACE USERS
 15 |   TEMPORARY TABLESPACE TEMP;
 16 | 
 17 | -- Direct grants, not through a role: functions, procedures, triggers and views
 18 | -- are compiled against direct privileges only.
 19 | GRANT CREATE SESSION TO USER1 WITH ADMIN OPTION;
 20 | GRANT CREATE TABLE     TO USER1;
 21 | GRANT CREATE SEQUENCE  TO USER1;
 22 | GRANT CREATE VIEW      TO USER1;
 23 | GRANT CREATE PROCEDURE TO USER1;
 24 | GRANT CREATE TRIGGER   TO USER1;
 25 | 
 26 | -- Without a quota USER1 cannot store a single segment.
 27 | ALTER USER USER1 QUOTA UNLIMITED ON USERS;
 28 | 
 29 | -- USER2 only types DML, it owns nothing -> no quota needed.
 30 | 
 31 | -- data dictionary proof
 32 | COLUMN GRANTEE   FORMAT A10
 33 | COLUMN PRIVILEGE FORMAT A28
 34 | 
 35 | PROMPT System privileges granted to USER1 / USER2
 36 | SELECT GRANTEE, PRIVILEGE, ADMIN_OPTION
 37 | FROM   DBA_SYS_PRIVS
 38 | WHERE  GRANTEE IN ('USER1','USER2')
 39 | ORDER  BY GRANTEE, PRIVILEGE;
```


## 07_user1_grants.sql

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
 30 | -- Nothing is granted on RENTALS_LOG: the trigger is owned by USER1 and runs
 31 | -- with its owner's rights.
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


## 08_user2_inserts.sql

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


## 09_manager_alter_user.sql

```sql
  1 | -- File 09 - ALTER USER and session info (part c)
  2 | -- Run as MANAGER_USER, both steps in the same session
  3 | -- CONNECT MANAGER_USER/Manager#123@localhost:1521/FREEPDB1
  4 | 
  5 | SET LINESIZE 200
  6 | SET PAGESIZE 100
  7 | 
  8 | -- (a) change the password
  9 | ALTER USER USER2 IDENTIFIED BY User2#456;
 10 | 
 11 | -- (b) lock, then UNLOCK again - USER2 must not stay locked
 12 | ALTER USER USER2 ACCOUNT LOCK;
 13 | ALTER USER USER2 ACCOUNT UNLOCK;
 14 | 
 15 | -- (c) change the quota
 16 | ALTER USER USER2 QUOTA 10M ON USERS;
 17 | 
 18 | PROMPT USER2 after the change (DBA_USERS)
 19 | COLUMN USERNAME FORMAT A12
 20 | COLUMN ACCOUNT_STATUS FORMAT A16
 21 | COLUMN DEFAULT_TABLESPACE FORMAT A16
 22 | SELECT USERNAME, ACCOUNT_STATUS, DEFAULT_TABLESPACE
 23 | FROM   DBA_USERS
 24 | WHERE  USERNAME = 'USER2';
 25 | 
 26 | PROMPT Quota of USER2 (DBA_TS_QUOTAS)
 27 | SELECT USERNAME, TABLESPACE_NAME, MAX_BYTES
 28 | FROM   DBA_TS_QUOTAS
 29 | WHERE  USERNAME = 'USER2';
 30 | 
 31 | PROMPT Current session (V$SESSION filtered by SYS_CONTEXT)
 32 | COLUMN USERNAME FORMAT A14
 33 | COLUMN PROGRAM  FORMAT A24
 34 | SELECT USERNAME, SID, SERIAL#, PROGRAM
 35 | FROM   V$SESSION
 36 | WHERE  SID = SYS_CONTEXT('USERENV','SID');
 37 | 
 38 | -- Note: the new password of USER2 is User2#456 from now on.
```
