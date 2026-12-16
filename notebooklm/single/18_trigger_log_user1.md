# 18_trigger_log_user1.sql

This file has 24 lines. Every line is numbered on the left.
A complete walkthrough must cover all 24 lines in order.

```sql
  1 | -- File 18 - Trigger log contents (part k)
  2 | -- Run as USER1   (the owner of RENTALS_LOG)
  3 | --           CONNECT USER1/User1#123@localhost:1521/FREEPDB1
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
