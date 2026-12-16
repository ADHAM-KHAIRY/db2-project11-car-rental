# Project 11 - Car Rental System: EP4 views report query

Scripts with line numbers on the left of each line.


## 05_user1_views.sql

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


## 14_views_output.sql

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


## 12_report_block.sql

```sql
  1 | -- File 12 - Report block (part f)
  2 | -- Run as USER1
  3 | -- Cursor FOR LOOP over one joined query, DBMS_OUTPUT.PUT_LINE
  4 | -- for every record, IF / ELSIF / ELSE for the status label:
  5 | --   ACTIVE -> 'On rent', RETURNED -> 'Returned',
  6 | --   CANCELLED -> 'Cancelled'
  7 | 
  8 | SET SERVEROUTPUT ON SIZE UNLIMITED
  9 | SET LINESIZE 200
 10 | 
 11 | DECLARE
 12 |   v_label   VARCHAR2(20);
 13 |   v_count   PLS_INTEGER := 0;
 14 |   v_revenue NUMBER := 0;
 15 | BEGIN
 16 |   DBMS_OUTPUT.PUT_LINE(RPAD('-', 106, '-'));
 17 |   DBMS_OUTPUT.PUT_LINE(
 18 |        RPAD('CUSTOMER', 18) || RPAD('CAR MODEL', 18) || RPAD('CATEGORY', 10)
 19 |     || RPAD('RENTAL', 12)   || RPAD('RETURN', 12)
 20 |     || LPAD('COST', 12)     || '  ' || 'STATUS');
 21 |   DBMS_OUTPUT.PUT_LINE(RPAD('-', 106, '-'));
 22 | 
 23 |   FOR rec IN (
 24 |       SELECT cu.Name        AS customer_name,
 25 |              ca.Model       AS car_model,
 26 |              ca.Category    AS car_category,
 27 |              r.RentalDate,
 28 |              r.ReturnDate,
 29 |              r.Cost,
 30 |              r.Status
 31 |       FROM   RENTALS   r
 32 |              JOIN CARS      ca ON ca.CarID      = r.CarID
 33 |              JOIN CUSTOMERS cu ON cu.CustomerID = r.CustomerID
 34 |       ORDER  BY r.RentalID )
 35 |   LOOP
 36 |     IF rec.Status = 'ACTIVE' THEN
 37 |       v_label := 'On rent';
 38 |     ELSIF rec.Status = 'RETURNED' THEN
 39 |       v_label := 'Returned';
 40 |     ELSIF rec.Status = 'CANCELLED' THEN
 41 |       v_label := 'Cancelled';
 42 |     ELSE
 43 |       v_label := 'Unknown';
 44 |     END IF;
 45 | 
 46 |     DBMS_OUTPUT.PUT_LINE(
 47 |          RPAD(rec.customer_name, 18)
 48 |       || RPAD(rec.car_model, 18)
 49 |       || RPAD(rec.car_category, 10)
 50 |       || RPAD(TO_CHAR(rec.RentalDate, 'DD-MON-YY'), 12)
 51 |       || RPAD(TO_CHAR(rec.ReturnDate, 'DD-MON-YY'), 12)
 52 |       || LPAD(TO_CHAR(rec.Cost, '99999990.99'), 12)
 53 |       || '  ' || v_label);
 54 | 
 55 |     v_count := v_count + 1;
 56 |     IF rec.Status <> 'CANCELLED' THEN
 57 |       v_revenue := v_revenue + rec.Cost;
 58 |     END IF;
 59 |   END LOOP;
 60 | 
 61 |   DBMS_OUTPUT.PUT_LINE(RPAD('-', 106, '-'));
 62 |   DBMS_OUTPUT.PUT_LINE('Rentals listed : ' || v_count);
 63 |   DBMS_OUTPUT.PUT_LINE('Revenue (cancelled excluded) : ' || TO_CHAR(v_revenue, '99999990.99'));
 64 | END;
 65 | /
```


## 13_extra_query.sql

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
