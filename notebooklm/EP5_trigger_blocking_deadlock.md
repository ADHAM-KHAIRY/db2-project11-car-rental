# Project 11 - Car Rental System: EP5 trigger blocking deadlock

Scripts with line numbers on the left of each line.


## 06_user1_trigger.sql

```sql
  1 | -- File 06 - Trigger on RENTALS (part k)
  2 | -- Run as USER1
  3 | -- AFTER INSERT OR UPDATE ... FOR EACH ROW, with the INSERTING /
  4 | -- UPDATING predicates. The trigger runs with its owner's rights,
  5 | -- so USER2 needs no privilege at all on RENTALS_LOG.
  6 | -- Created BEFORE the demonstrations (file 17).
  7 | 
  8 | SET SERVEROUTPUT ON
  9 | 
 10 | CREATE OR REPLACE TRIGGER TRG_RENTALS_LOG
 11 | AFTER INSERT OR UPDATE ON RENTALS
 12 | FOR EACH ROW
 13 | DECLARE
 14 |   v_action RENTALS_LOG.ActionType%TYPE;
 15 | BEGIN
 16 |   IF INSERTING THEN
 17 |     v_action := 'INSERT';
 18 |   ELSIF UPDATING THEN
 19 |     v_action := 'UPDATE';
 20 |   END IF;
 21 | 
 22 |   INSERT INTO RENTALS_LOG (LogID, RentalID, ActionType, ActionTime)
 23 |   VALUES (SEQ_RENTALS_LOG.NEXTVAL,
 24 |           NVL(:NEW.RentalID, :OLD.RentalID),
 25 |           v_action,
 26 |           SYSTIMESTAMP);
 27 | END TRG_RENTALS_LOG;
 28 | /
 29 | 
 30 | SHOW ERRORS
 31 | 
 32 | COLUMN TRIGGER_NAME FORMAT A20
 33 | SELECT TRIGGER_NAME, TRIGGER_TYPE, TRIGGERING_EVENT, STATUS
 34 | FROM   USER_TRIGGERS
 35 | WHERE  TABLE_NAME = 'RENTALS';
```


## 17_trigger_demo_user2.sql

```sql
  1 | -- File 17 - Trigger demonstration, DML part (part k)
  2 | -- Run as USER2. The trigger writes into USER1's log even though USER2 holds
  3 | -- no privilege on it.
  4 | -- CONNECT USER2/User2#456@localhost:1521/FREEPDB1
  5 | -- Then read the log with file 18 as USER1.
  6 | 
  7 | SET LINESIZE 200
  8 | SET PAGESIZE 100
  9 | 
 10 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 11 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 2, 3, DATE '2026-12-26', DATE '2026-12-29', 1200.00, 'ACTIVE');
 12 | 
 13 | UPDATE USER1.RENTALS
 14 | SET    Status = 'RETURNED'
 15 | WHERE  RentalID = 3;
 16 | 
 17 | COMMIT;
 18 | 
 19 | SELECT RentalID, CarID, CustomerID, Cost, Status
 20 | FROM   USER1.RENTALS
 21 | ORDER  BY RentalID;
```


## 18_trigger_log_user1.sql

```sql
  1 | -- File 18 - Trigger log contents (part k)
  2 | -- Run as USER1, the owner of RENTALS_LOG
  3 | -- CONNECT USER1/User1#123@localhost:1521/FREEPDB1
  4 | 
  5 | SET LINESIZE 200
  6 | SET PAGESIZE 100
  7 | COLUMN ACTIONTYPE FORMAT A10
  8 | COLUMN ACTIONTIME FORMAT A32
  9 | 
 10 | PROMPT RENTALS_LOG : every INSERT and UPDATE on RENTALS
 11 | SELECT LogID, RentalID, ActionType, ActionTime
 12 | FROM   RENTALS_LOG
 13 | ORDER  BY LogID;
 14 | 
 15 | PROMPT the two rows written by file 17 (the newest ones)
 16 | SELECT LogID, RentalID, ActionType, ActionTime
 17 | FROM   RENTALS_LOG
 18 | ORDER  BY LogID DESC
 19 | FETCH FIRST 2 ROWS ONLY;
 20 | 
 21 | PROMPT count per action type
 22 | SELECT ActionType, COUNT(*) AS Rows_Logged
 23 | FROM   RENTALS_LOG
 24 | GROUP  BY ActionType;
```


## 15_blocking_demo.sql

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


## 16_deadlock_demo.sql

```sql
  1 | -- File 16 - Deadlock demonstration (part j): RENTALS against CARS
  2 | -- Two SQL*Plus windows. Run the steps strictly in this order.
  3 | --   Session A : USER1
  4 | --   Session B : USER2   (password User2#456 after file 09)
  5 | -- Row A = RENTALS.RentalID = 5   Row R = CARS.CarID = 4
  6 | -- Make sure no other session holds a lock on those two rows
  7 | -- (commit / rollback the blocking demo first).
  8 | 
  9 | -- Step 1: SESSION A (USER1)
 10 | -- CONNECT USER1/User1#123@localhost:1521/FREEPDB1
 11 | UPDATE RENTALS
 12 | SET    Status = 'RETURNED'
 13 | WHERE  RentalID = 5;        -- row A locked, no commit
 14 | 
 15 | -- Step 2: SESSION B (USER2)
 16 | -- CONNECT USER2/User2#456@localhost:1521/FREEPDB1
 17 | UPDATE USER1.CARS
 18 | SET    DailyRate = DailyRate + 25
 19 | WHERE  CarID = 4;           -- row R locked, no commit
 20 | 
 21 | -- Step 3: SESSION A (USER1)
 22 | UPDATE CARS
 23 | SET    DailyRate = DailyRate + 10
 24 | WHERE  CarID = 4;           -- waits for session B
 25 | 
 26 | -- Step 4: SESSION B (USER2)
 27 | UPDATE USER1.RENTALS
 28 | SET    Cost = Cost + 10
 29 | WHERE  RentalID = 5;        -- waits for session A  -> DEADLOCK
 30 | 
 31 | -- Within a few seconds ONE of the two sessions gets:
 32 | --   ORA-00060: deadlock detected while waiting for resource
 33 | -- Oracle rolls back only the FAILED STATEMENT, not the whole
 34 | -- transaction, so both sessions still hold their first lock.
 35 | 
 36 | -- Step 5: BOTH SESSIONS
 37 | -- in the session that received ORA-00060:
 38 | ROLLBACK;
 39 | -- then in the other session:
 40 | ROLLBACK;
 41 | 
 42 | -- proof that nothing was changed
 43 | SELECT RentalID, Cost, Status FROM USER1.RENTALS WHERE RentalID = 5;
 44 | SELECT CarID, Model, DailyRate FROM USER1.CARS   WHERE CarID = 4;
 45 | 
 46 | -- Optional (SYS): the deadlock is also written to the alert log
 47 | -- and to a trace file:
 48 | -- SELECT VALUE FROM V$DIAG_INFO WHERE NAME = 'Default Trace File';
```
