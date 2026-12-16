# 01_manager_setup.sql

This file has 41 lines. Every line is numbered on the left.
A complete walkthrough must cover all 41 lines in order.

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
