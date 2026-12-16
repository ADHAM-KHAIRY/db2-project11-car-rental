# Project 11 - Car Rental System: EP1 users and privileges

Scripts with line numbers on the left of each line.


## 00_dba_setup.sql

```sql
  1 | -- PROJECT 11 : CAR RENTAL SYSTEM
  2 | -- File 00 - DBA setup (part a)
  3 | -- Run as SYS / SYSTEM  (connected to the PDB, not CDB$ROOT)
  4 | --           sqlplus sys/<pwd>@localhost:1521/FREEPDB1 as sysdba
  5 | -- If you must work in CDB$ROOT, prefix every user / role name
  6 | -- with C##  (C##MANAGER_USER, C##MANAGER_ROLE, C##USER1, ...).
  7 | 
  8 | SET SERVEROUTPUT ON
  9 | SET LINESIZE 200
 10 | SET PAGESIZE 100
 11 | 
 12 | -- Make sure we are in the PDB and not in the root container
 13 | SHOW CON_NAME
 14 | 
 15 | -- ---- clean-up (the 4 DROPs fail with ORA-01918 / ORA-01919
 16 | --      on a fresh database; ignore those errors)
 17 | DROP USER USER2 CASCADE;
 18 | DROP USER USER1 CASCADE;
 19 | DROP USER MANAGER_USER CASCADE;
 20 | DROP ROLE MANAGER_ROLE;
 21 | 
 22 | -- 1. the custom role
 23 | CREATE ROLE MANAGER_ROLE;
 24 | 
 25 | GRANT CREATE SESSION      TO MANAGER_ROLE;
 26 | GRANT CREATE USER         TO MANAGER_ROLE;
 27 | GRANT ALTER USER          TO MANAGER_ROLE;
 28 | GRANT GRANT ANY PRIVILEGE TO MANAGER_ROLE;
 29 | GRANT SELECT ON SYS.V_$SESSION TO MANAGER_ROLE;
 30 | 
 31 | -- 2. the Manager account
 32 | CREATE USER MANAGER_USER IDENTIFIED BY Manager#123
 33 |   DEFAULT TABLESPACE USERS
 34 |   TEMPORARY TABLESPACE TEMP;
 35 | 
 36 | ALTER USER MANAGER_USER QUOTA UNLIMITED ON USERS;
 37 | 
 38 | -- the Manager gets everything THROUGH THE ROLE (plain SQL only)
 39 | GRANT MANAGER_ROLE TO MANAGER_USER;
 40 | 
 41 | -- Addition to the schema of General Rules Section 2, explained:
 42 | -- the Manager is asked to VERIFY the privileges in the data
 43 | -- dictionary, and DBA_* views are not visible to a normal user.
 44 | -- SELECT_CATALOG_ROLE is a built-in role; role privileges are
 45 | -- enough because the Manager only runs plain SQL.
 46 | GRANT SELECT_CATALOG_ROLE TO MANAGER_USER;
 47 | 
 48 | -- data dictionary proof (part a)
 49 | COLUMN GRANTEE   FORMAT A18
 50 | COLUMN PRIVILEGE FORMAT A28
 51 | COLUMN OWNER     FORMAT A12
 52 | COLUMN TABLE_NAME FORMAT A14
 53 | 
 54 | PROMPT System privileges of MANAGER_ROLE (DBA_SYS_PRIVS)
 55 | SELECT GRANTEE, PRIVILEGE, ADMIN_OPTION
 56 | FROM   DBA_SYS_PRIVS
 57 | WHERE  GRANTEE = 'MANAGER_ROLE'
 58 | ORDER  BY PRIVILEGE;
 59 | 
 60 | PROMPT Role granted to the Manager (DBA_ROLE_PRIVS)
 61 | SELECT GRANTEE, GRANTED_ROLE, ADMIN_OPTION, DEFAULT_ROLE
 62 | FROM   DBA_ROLE_PRIVS
 63 | WHERE  GRANTEE = 'MANAGER_USER';
 64 | 
 65 | PROMPT Object privilege held by the role (DBA_TAB_PRIVS)
 66 | SELECT GRANTEE, OWNER, TABLE_NAME, PRIVILEGE
 67 | FROM   DBA_TAB_PRIVS
 68 | WHERE  GRANTEE = 'MANAGER_ROLE';
```


## 01_manager_setup.sql

```sql
  1 | -- File 01 - Manager creates USER1 and USER2 (part a)
  2 | -- Run as MANAGER_USER
  3 | --           CONNECT MANAGER_USER/Manager#123@localhost:1521/FREEPDB1
  4 | 
  5 | SET SERVEROUTPUT ON
  6 | SET LINESIZE 200
  7 | SET PAGESIZE 100
  8 | 
  9 | -- 1. the two project accounts
 10 | CREATE USER USER1 IDENTIFIED BY User1#123
 11 |   DEFAULT TABLESPACE USERS
 12 |   TEMPORARY TABLESPACE TEMP;
 13 | 
 14 | CREATE USER USER2 IDENTIFIED BY User2#123
 15 |   DEFAULT TABLESPACE USERS
 16 |   TEMPORARY TABLESPACE TEMP;
 17 | 
 18 | -- 2. direct system privileges for USER1 (object owner)
 19 | -- Direct grants, not through a role: PL/SQL objects (functions,
 20 | -- procedure, trigger, views) need direct privileges.
 21 | GRANT CREATE SESSION TO USER1 WITH ADMIN OPTION;
 22 | GRANT CREATE TABLE     TO USER1;
 23 | GRANT CREATE SEQUENCE  TO USER1;
 24 | GRANT CREATE VIEW      TO USER1;
 25 | GRANT CREATE PROCEDURE TO USER1;
 26 | GRANT CREATE TRIGGER   TO USER1;
 27 | 
 28 | -- 3. quota so USER1 can actually store segments
 29 | ALTER USER USER1 QUOTA UNLIMITED ON USERS;
 30 | 
 31 | -- USER2 only types DML, it owns nothing -> no quota needed.
 32 | 
 33 | -- data dictionary proof
 34 | COLUMN GRANTEE   FORMAT A10
 35 | COLUMN PRIVILEGE FORMAT A28
 36 | 
 37 | PROMPT System privileges granted to USER1 / USER2
 38 | SELECT GRANTEE, PRIVILEGE, ADMIN_OPTION
 39 | FROM   DBA_SYS_PRIVS
 40 | WHERE  GRANTEE IN ('USER1','USER2')
 41 | ORDER  BY GRANTEE, PRIVILEGE;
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


## 08_user2_inserts.sql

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


## 09_manager_alter_user.sql

```sql
  1 | -- File 09 - ALTER USER and session info (part c)
  2 | -- Run as MANAGER_USER   (same session for both steps)
  3 | --           CONNECT MANAGER_USER/Manager#123@localhost:1521/FREEPDB1
  4 | 
  5 | SET LINESIZE 200
  6 | SET PAGESIZE 100
  7 | 
  8 | -- 1. the Manager modifies USER2
  9 | -- (a) change the password
 10 | ALTER USER USER2 IDENTIFIED BY User2#456;
 11 | 
 12 | -- (b) lock, then UNLOCK again - USER2 must not stay locked
 13 | ALTER USER USER2 ACCOUNT LOCK;
 14 | ALTER USER USER2 ACCOUNT UNLOCK;
 15 | 
 16 | -- (c) change the quota
 17 | ALTER USER USER2 QUOTA 10M ON USERS;
 18 | 
 19 | PROMPT USER2 after the change (DBA_USERS)
 20 | COLUMN USERNAME FORMAT A12
 21 | COLUMN ACCOUNT_STATUS FORMAT A16
 22 | COLUMN DEFAULT_TABLESPACE FORMAT A16
 23 | SELECT USERNAME, ACCOUNT_STATUS, DEFAULT_TABLESPACE
 24 | FROM   DBA_USERS
 25 | WHERE  USERNAME = 'USER2';
 26 | 
 27 | PROMPT Quota of USER2 (DBA_TS_QUOTAS)
 28 | SELECT USERNAME, TABLESPACE_NAME, MAX_BYTES
 29 | FROM   DBA_TS_QUOTAS
 30 | WHERE  USERNAME = 'USER2';
 31 | 
 32 | -- 2. current session: username, SID, SERIAL#
 33 | PROMPT Current session (V$SESSION filtered by SYS_CONTEXT)
 34 | COLUMN USERNAME FORMAT A14
 35 | COLUMN PROGRAM  FORMAT A24
 36 | SELECT USERNAME, SID, SERIAL#, PROGRAM
 37 | FROM   V$SESSION
 38 | WHERE  SID = SYS_CONTEXT('USERENV','SID');
 39 | 
 40 | -- Note: the new password of USER2 is User2#456 from now on.
```
