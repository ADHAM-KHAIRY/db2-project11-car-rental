# 16_deadlock_demo.sql

This file has 49 lines. Every line is numbered on the left.
A complete walkthrough must cover all 49 lines in order.

```sql
  1 | -- File 16 - Deadlock demonstration (part j)
  2 | --           RENTALS (transaction table) vs CARS (reference table)
  3 | -- Two SQL*Plus windows. Run the steps strictly in this order.
  4 | --   Session A : USER1
  5 | --   Session B : USER2   (password User2#456 after file 09)
  6 | -- Row A = RENTALS.RentalID = 5   Row R = CARS.CarID = 4
  7 | -- Make sure no other session holds a lock on those two rows
  8 | -- (commit / rollback the blocking demo first).
  9 | 
 10 | -- Step 1: SESSION A (USER1)
 11 | -- CONNECT USER1/User1#123@localhost:1521/FREEPDB1
 12 | UPDATE RENTALS
 13 | SET    Status = 'RETURNED'
 14 | WHERE  RentalID = 5;        -- row A locked, no commit
 15 | 
 16 | -- Step 2: SESSION B (USER2)
 17 | -- CONNECT USER2/User2#456@localhost:1521/FREEPDB1
 18 | UPDATE USER1.CARS
 19 | SET    DailyRate = DailyRate + 25
 20 | WHERE  CarID = 4;           -- row R locked, no commit
 21 | 
 22 | -- Step 3: SESSION A (USER1)
 23 | UPDATE CARS
 24 | SET    DailyRate = DailyRate + 10
 25 | WHERE  CarID = 4;           -- waits for session B
 26 | 
 27 | -- Step 4: SESSION B (USER2)
 28 | UPDATE USER1.RENTALS
 29 | SET    Cost = Cost + 10
 30 | WHERE  RentalID = 5;        -- waits for session A  -> DEADLOCK
 31 | 
 32 | -- Within a few seconds ONE of the two sessions gets:
 33 | --   ORA-00060: deadlock detected while waiting for resource
 34 | -- Oracle rolls back only the FAILED STATEMENT, not the whole
 35 | -- transaction, so both sessions still hold their first lock.
 36 | 
 37 | -- Step 5: BOTH SESSIONS
 38 | -- in the session that received ORA-00060:
 39 | ROLLBACK;
 40 | -- then in the other session:
 41 | ROLLBACK;
 42 | 
 43 | -- proof that nothing was changed
 44 | SELECT RentalID, Cost, Status FROM USER1.RENTALS WHERE RentalID = 5;
 45 | SELECT CarID, Model, DailyRate FROM USER1.CARS   WHERE CarID = 4;
 46 | 
 47 | -- Optional (SYS): the deadlock is also written to the alert log
 48 | -- and to a trace file:
 49 | -- SELECT VALUE FROM V$DIAG_INFO WHERE NAME = 'Default Trace File';
```
