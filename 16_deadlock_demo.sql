-- ============================================================
-- FILE 16 : DEADLOCK DEMONSTRATION              (part j)
--           RENTALS (transaction table) vs CARS (reference table)
-- ------------------------------------------------------------
-- TWO SQL*Plus windows. Run the steps strictly in this order.
--   Session A : USER1
--   Session B : USER2   (password User2#456 after file 09)
-- Row A = RENTALS.RentalID = 5   Row R = CARS.CarID = 4
-- Make sure no other session holds a lock on those two rows
-- (commit / rollback the blocking demo first).
-- ============================================================


-- ############ STEP 1 - SESSION A (USER1) ####################
-- CONNECT USER1/User1#123@localhost:1521/FREEPDB1
UPDATE RENTALS
SET    Status = 'RETURNED'
WHERE  RentalID = 5;        -- row A locked, NO COMMIT


-- ############ STEP 2 - SESSION B (USER2) ####################
-- CONNECT USER2/User2#456@localhost:1521/FREEPDB1
UPDATE USER1.CARS
SET    DailyRate = DailyRate + 25
WHERE  CarID = 4;           -- row R locked, NO COMMIT


-- ############ STEP 3 - SESSION A (USER1) ####################
UPDATE CARS
SET    DailyRate = DailyRate + 10
WHERE  CarID = 4;           -- waits for session B


-- ############ STEP 4 - SESSION B (USER2) ####################
UPDATE USER1.RENTALS
SET    Cost = Cost + 10
WHERE  RentalID = 5;        -- waits for session A  -> DEADLOCK

-- Within a few seconds ONE of the two sessions gets:
--   ORA-00060: deadlock detected while waiting for resource
-- Oracle rolls back only the FAILED STATEMENT, not the whole
-- transaction, so both sessions still hold their first lock.


-- ############ STEP 5 - BOTH SESSIONS ########################
-- in the session that received ORA-00060:
ROLLBACK;
-- then in the other session:
ROLLBACK;

-- ---- proof that nothing was changed ------------------------
SELECT RentalID, Cost, Status FROM USER1.RENTALS WHERE RentalID = 5;
SELECT CarID, Model, DailyRate FROM USER1.CARS   WHERE CarID = 4;

-- Optional (SYS): the deadlock is also written to the alert log
-- and to a trace file:
-- SELECT VALUE FROM V$DIAG_INFO WHERE NAME = 'Default Trace File';
