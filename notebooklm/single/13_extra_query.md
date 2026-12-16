# 13_extra_query.sql

This file has 28 lines. Every line is numbered on the left.
A complete walkthrough must cover all 28 lines in order.

```sql
  1 | -- File 13 - Additional SQL query (part g)
  2 | -- Run as USER1
  3 | -- Car categories with: number of rentals, total days rented and
  4 | -- total revenue. It joins CARS and RENTALS and is not a copy of
  5 | -- V_RENTALS_DETAILS (that view is row-per-rental, this is an
  6 | -- aggregate per category with the days column and the ranking).
  7 | 
  8 | SET LINESIZE 200
  9 | SET PAGESIZE 100
 10 | 
 11 | COLUMN CAR_CATEGORY  FORMAT A12
 12 | COLUMN CARS_OWNED    FORMAT 999
 13 | COLUMN RENTALS_COUNT FORMAT 9999
 14 | COLUMN TOTAL_DAYS    FORMAT 99999
 15 | COLUMN TOTAL_REVENUE FORMAT 99999990.99
 16 | COLUMN AVG_COST      FORMAT 99999990.99
 17 | 
 18 | SELECT ca.Category                                        AS car_category,
 19 |        COUNT(DISTINCT ca.CarID)                           AS cars_owned,
 20 |        COUNT(r.RentalID)                                  AS rentals_count,
 21 |        NVL(SUM(CEIL(r.ReturnDate - r.RentalDate)), 0)     AS total_days,
 22 |        NVL(SUM(r.Cost), 0)                                AS total_revenue,
 23 |        NVL(ROUND(AVG(r.Cost), 2), 0)                      AS avg_cost
 24 | FROM   CARS ca
 25 |        LEFT JOIN RENTALS r ON r.CarID  = ca.CarID
 26 |                           AND r.Status <> 'CANCELLED'
 27 | GROUP  BY ca.Category
 28 | ORDER  BY total_revenue DESC;
```
