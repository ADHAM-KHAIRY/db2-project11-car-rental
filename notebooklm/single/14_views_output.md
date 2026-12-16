# 14_views_output.sql

This file has 18 lines. Every line is numbered on the left.
A complete walkthrough must cover all 18 lines in order.

```sql
  1 | -- File 14 - Output of the two views (part h)
  2 | -- Run as USER1
  3 | SET LINESIZE 200
  4 | SET PAGESIZE 100
  5 | 
  6 | COLUMN CUSTOMER_NAME FORMAT A16
  7 | COLUMN CAR_MODEL     FORMAT A18
  8 | COLUMN CAR_CATEGORY  FORMAT A12
  9 | COLUMN STATUS        FORMAT A10
 10 | COLUMN RENTAL_DAYS   FORMAT 9999
 11 | COLUMN COST          FORMAT 99999990.99
 12 | COLUMN TOTAL_COST    FORMAT 99999990.99
 13 | 
 14 | PROMPT SELECT * FROM V_RENTALS_DETAILS
 15 | SELECT * FROM V_RENTALS_DETAILS ORDER BY RentalID;
 16 | 
 17 | PROMPT SELECT * FROM V_RENTALS_SUMMARY
 18 | SELECT * FROM V_RENTALS_SUMMARY ORDER BY Car_Category;
```
