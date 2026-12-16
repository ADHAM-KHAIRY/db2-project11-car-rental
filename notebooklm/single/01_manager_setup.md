# 01_manager_setup.sql

This file has 39 lines. Every line is numbered on the left.
A complete walkthrough must cover all 39 lines in order.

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
