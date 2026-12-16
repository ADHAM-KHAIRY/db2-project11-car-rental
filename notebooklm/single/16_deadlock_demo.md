# 16_deadlock_demo.sql

This file has 48 lines. Every line is numbered on the left.
A complete walkthrough must cover all 48 lines in order.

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
