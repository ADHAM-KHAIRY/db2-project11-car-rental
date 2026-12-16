-- ============================================================
-- FILE 15 : BLOCKING DEMONSTRATION              (part i)
-- ------------------------------------------------------------
-- THREE SQL*Plus windows are needed. Run the steps in order,
-- one block per window. Do NOT paste the whole file at once.
--   Session A : USER1  (the blocker)
--   Session B : USER2  (the waiter)
--   Session C : MANAGER_USER or SYS (the observer)
-- Password of USER2 is User2#456 after file 09.
-- ============================================================


-- ############ SESSION A  (USER1) ############################
-- CONNECT USER1/User1#123@localhost:1521/FREEPDB1

-- Step 1: lock one row of the transaction table, NO COMMIT
UPDATE RENTALS
SET    Cost = Cost + 100
WHERE  RentalID = 3;

SELECT SID, SERIAL#, USERNAME FROM V$SESSION
WHERE  SID = SYS_CONTEXT('USERENV','SID');
-- ^ USER1 needs SELECT on V_$SESSION for this line; if it is not
--   granted, just read the SID of session A from session C below.

-- !!! DO NOT COMMIT YET !!!


-- ############ SESSION B  (USER2) ############################
-- CONNECT USER2/User2#456@localhost:1521/FREEPDB1

-- Step 2: the SAME row -> this statement hangs (it waits)
UPDATE USER1.RENTALS
SET    Cost = Cost + 50
WHERE  RentalID = 3;
-- the prompt does not come back: session B is BLOCKED


-- ############ SESSION C  (MANAGER_USER / SYS) ###############
-- CONNECT MANAGER_USER/Manager#123@localhost:1521/FREEPDB1

-- Step 3: identify the blocker and the waiter
SET LINESIZE 220
SET PAGESIZE 60
COLUMN USERNAME FORMAT A12
COLUMN EVENT    FORMAT A32
COLUMN ROLE     FORMAT A16

SELECT s.USERNAME,
       s.SID,
       s.SERIAL#,
       s.EVENT,
       s.BLOCKING_SESSION,
       CASE WHEN s.BLOCKING_SESSION IS NULL THEN 'BLOCKER (holds lock)'
            ELSE 'WAITING (blocked)' END AS ROLE
FROM   V$SESSION s
WHERE  s.USERNAME IN ('USER1','USER2')
ORDER  BY s.BLOCKING_SESSION NULLS FIRST;

-- Expected:  USER2 -> EVENT = 'enq: TX - row lock contention'
--                     BLOCKING_SESSION = SID of USER1
--            USER1 -> BLOCKING_SESSION is NULL  => the blocker

-- same information, written as an explicit blocker/waiter pair:
COLUMN BLOCKER_USER FORMAT A12
COLUMN WAITER_USER  FORMAT A12
SELECT b.USERNAME AS blocker_user, b.SID AS blocker_sid, b.SERIAL# AS blocker_serial,
       w.USERNAME AS waiter_user,  w.SID AS waiter_sid,  w.SERIAL#  AS waiter_serial,
       w.EVENT
FROM   V$SESSION w
       JOIN V$SESSION b ON b.SID = w.BLOCKING_SESSION
WHERE  w.BLOCKING_SESSION IS NOT NULL;


-- ############ SESSION A  (USER1) ############################
-- Step 4: release the lock
COMMIT;
-- -> session B's UPDATE finishes immediately ("1 row updated")


-- ############ SESSION B  (USER2) ############################
-- Step 5: tidy up
COMMIT;

SELECT RentalID, Cost FROM USER1.RENTALS WHERE RentalID = 3;
