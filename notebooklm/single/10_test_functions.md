# 10_test_functions.sql

This file has 31 lines. Every line is numbered on the left.
A complete walkthrough must cover all 31 lines in order.

```sql
  1 | -- File 10 - Testing the three functions (part d)
  2 | -- Run as USER1
  3 | SET LINESIZE 200
  4 | SET PAGESIZE 100
  5 | SET SERVEROUTPUT ON
  6 | 
  7 | -- d.1  Average Rental Cost per Car Category
  8 | PROMPT FN_AVG_RENTAL_COST
  9 | SELECT FN_AVG_RENTAL_COST('SUV')     AS AVG_SUV,
 10 |        FN_AVG_RENTAL_COST('ECONOMY') AS AVG_ECONOMY,
 11 |        FN_AVG_RENTAL_COST('LUXURY')  AS AVG_LUXURY,   -- 0: only rental is CANCELLED
 12 |        FN_AVG_RENTAL_COST('TRUCK')   AS AVG_UNKNOWN   -- 0: no such category
 13 | FROM   DUAL;
 14 | 
 15 | -- d.2  Total rental cost per Customer
 16 | PROMPT FN_TOTAL_CUSTOMER_COST
 17 | SELECT FN_TOTAL_CUSTOMER_COST(1) AS CUST_1,
 18 |        FN_TOTAL_CUSTOMER_COST(3) AS CUST_3,
 19 |        FN_TOTAL_CUSTOMER_COST(4) AS CUST_4,   -- 0: his rental is CANCELLED
 20 |        FN_TOTAL_CUSTOMER_COST(99) AS CUST_99  -- 0: customer does not exist
 21 | FROM   DUAL;
 22 | 
 23 | -- same function over every customer
 24 | COLUMN NAME FORMAT A18
 25 | SELECT c.CustomerID, c.Name, FN_TOTAL_CUSTOMER_COST(c.CustomerID) AS TOTAL_SPENT
 26 | FROM   CUSTOMERS c
 27 | ORDER  BY c.CustomerID;
 28 | 
 29 | -- d.3  Most rented Car
 30 | PROMPT FN_MOST_RENTED_CAR
 31 | SELECT FN_MOST_RENTED_CAR AS MOST_RENTED_MODEL FROM DUAL;
```
