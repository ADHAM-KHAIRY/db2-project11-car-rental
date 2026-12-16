# 09_manager_alter_user.sql

This file has 38 lines. Every line is numbered on the left.
A complete walkthrough must cover all 38 lines in order.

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
