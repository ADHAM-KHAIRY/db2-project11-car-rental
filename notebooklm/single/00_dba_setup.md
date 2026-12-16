# 00_dba_setup.sql

This file has 68 lines. Every line is numbered on the left.
A complete walkthrough must cover all 68 lines in order.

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
