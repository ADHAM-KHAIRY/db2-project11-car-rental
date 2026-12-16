# 05_user1_views.sql

This file has 37 lines. Every line is numbered on the left.
A complete walkthrough must cover all 37 lines in order.

```sql
  1 | -- File 05 - The two views (part h)
  2 | -- Run as USER1
  3 | SET LINESIZE 200
  4 | SET PAGESIZE 100
  5 | 
  6 | -- h.1  V_RENTALS_DETAILS
  7 | -- Rentals with Customer Name, Car Model, Category and number of days
  8 | CREATE OR REPLACE VIEW V_RENTALS_DETAILS AS
  9 | SELECT r.RentalID,
 10 |        cu.Name          AS Customer_Name,
 11 |        ca.Model         AS Car_Model,
 12 |        ca.Category      AS Car_Category,
 13 |        r.RentalDate,
 14 |        r.ReturnDate,
 15 |        CEIL(r.ReturnDate - r.RentalDate) AS Rental_Days,
 16 |        r.Cost,
 17 |        r.Status
 18 | FROM   RENTALS   r
 19 |        JOIN CARS      ca ON ca.CarID      = r.CarID
 20 |        JOIN CUSTOMERS cu ON cu.CustomerID = r.CustomerID;
 21 | 
 22 | -- h.2  V_RENTALS_SUMMARY
 23 | -- number of rentals and total Cost per Car Category
 24 | CREATE OR REPLACE VIEW V_RENTALS_SUMMARY AS
 25 | SELECT ca.Category          AS Car_Category,
 26 |        COUNT(r.RentalID)    AS Rentals_Count,
 27 |        NVL(SUM(r.Cost), 0)  AS Total_Cost
 28 | FROM   CARS ca
 29 |        LEFT JOIN RENTALS r ON r.CarID = ca.CarID
 30 |                           AND r.Status <> 'CANCELLED'
 31 | GROUP  BY ca.Category;
 32 | 
 33 | COLUMN VIEW_NAME FORMAT A22
 34 | SELECT VIEW_NAME FROM USER_VIEWS ORDER BY VIEW_NAME;
 35 | 
 36 | -- SELECT * on both views is shown in file 14, after USER2 has
 37 | -- loaded the transaction table.
```
