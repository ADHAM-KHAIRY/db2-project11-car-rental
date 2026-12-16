# 15_blocking_demo.sql

This file has 77 lines. Every line is numbered on the left.
A complete walkthrough must cover all 77 lines in order.

```sql
  1 | -- File 15 - Blocking demonstration (part i)
  2 | -- Three SQL*Plus windows are needed. Run the steps in order,
  3 | -- one block per window. Do NOT paste the whole file at once.
  4 | --   Session A : USER1  (the blocker)
  5 | --   Session B : USER2  (the waiter)
  6 | --   Session C : MANAGER_USER or SYS (the observer)
  7 | -- Password of USER2 is User2#456 after file 09.
  8 | 
  9 | -- SESSION A  (USER1)
 10 | -- CONNECT USER1/User1#123@localhost:1521/FREEPDB1
 11 | 
 12 | -- Step 1: lock one row of the transaction table, no commit
 13 | UPDATE RENTALS
 14 | SET    Cost = Cost + 100
 15 | WHERE  RentalID = 3;
 16 | 
 17 | SELECT SID, SERIAL#, USERNAME FROM V$SESSION
 18 | WHERE  SID = SYS_CONTEXT('USERENV','SID');
 19 | -- ^ USER1 needs SELECT on V_$SESSION for this line; if it is not
 20 | --   granted, just read the SID of session A from session C below.
 21 | 
 22 | -- Do not commit yet.
 23 | 
 24 | -- SESSION B  (USER2)
 25 | -- CONNECT USER2/User2#456@localhost:1521/FREEPDB1
 26 | 
 27 | -- Step 2: the same row -> this statement hangs (it waits)
 28 | UPDATE USER1.RENTALS
 29 | SET    Cost = Cost + 50
 30 | WHERE  RentalID = 3;
 31 | -- the prompt does not come back: session B is BLOCKED
 32 | 
 33 | -- SESSION C  (MANAGER_USER / SYS)
 34 | -- CONNECT MANAGER_USER/Manager#123@localhost:1521/FREEPDB1
 35 | 
 36 | -- Step 3: identify the blocker and the waiter
 37 | SET LINESIZE 220
 38 | SET PAGESIZE 60
 39 | COLUMN USERNAME FORMAT A12
 40 | COLUMN EVENT    FORMAT A32
 41 | COLUMN ROLE     FORMAT A16
 42 | 
 43 | SELECT s.USERNAME,
 44 |        s.SID,
 45 |        s.SERIAL#,
 46 |        s.EVENT,
 47 |        s.BLOCKING_SESSION,
 48 |        CASE WHEN s.BLOCKING_SESSION IS NULL THEN 'BLOCKER (holds lock)'
 49 |             ELSE 'WAITING (blocked)' END AS ROLE
 50 | FROM   V$SESSION s
 51 | WHERE  s.USERNAME IN ('USER1','USER2')
 52 | ORDER  BY s.BLOCKING_SESSION NULLS FIRST;
 53 | 
 54 | -- Expected:  USER2 -> EVENT = 'enq: TX - row lock contention'
 55 | --                     BLOCKING_SESSION = SID of USER1
 56 | --            USER1 -> BLOCKING_SESSION is NULL  => the blocker
 57 | 
 58 | -- same information, written as an explicit blocker/waiter pair:
 59 | COLUMN BLOCKER_USER FORMAT A12
 60 | COLUMN WAITER_USER  FORMAT A12
 61 | SELECT b.USERNAME AS blocker_user, b.SID AS blocker_sid, b.SERIAL# AS blocker_serial,
 62 |        w.USERNAME AS waiter_user,  w.SID AS waiter_sid,  w.SERIAL#  AS waiter_serial,
 63 |        w.EVENT
 64 | FROM   V$SESSION w
 65 |        JOIN V$SESSION b ON b.SID = w.BLOCKING_SESSION
 66 | WHERE  w.BLOCKING_SESSION IS NOT NULL;
 67 | 
 68 | -- SESSION A  (USER1)
 69 | -- Step 4: release the lock
 70 | COMMIT;
 71 | -- -> session B's UPDATE finishes immediately ("1 row updated")
 72 | 
 73 | -- SESSION B  (USER2)
 74 | -- Step 5: tidy up
 75 | COMMIT;
 76 | 
 77 | SELECT RentalID, Cost FROM USER1.RENTALS WHERE RentalID = 3;
```
