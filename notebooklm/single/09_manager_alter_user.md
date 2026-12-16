# 09_manager_alter_user.sql

This file has 40 lines. Every line is numbered on the left.
A complete walkthrough must cover all 40 lines in order.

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
