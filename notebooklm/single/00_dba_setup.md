# 00_dba_setup.sql

This file has 54 lines. Every line is numbered on the left.
A complete walkthrough must cover all 54 lines in order.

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
