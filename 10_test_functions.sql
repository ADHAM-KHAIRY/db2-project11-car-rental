-- ============================================================
-- FILE 10 : TESTING THE 3 FUNCTIONS             (part d)
-- RUN AS  : USER1
-- ============================================================

SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON

-- ---- d.1  Average Rental Cost per Car Category -------------
PROMPT === FN_AVG_RENTAL_COST ===
SELECT FN_AVG_RENTAL_COST('SUV')     AS AVG_SUV,
       FN_AVG_RENTAL_COST('ECONOMY') AS AVG_ECONOMY,
       FN_AVG_RENTAL_COST('LUXURY')  AS AVG_LUXURY,   -- 0: only rental is CANCELLED
       FN_AVG_RENTAL_COST('TRUCK')   AS AVG_UNKNOWN   -- 0: no such category
FROM   DUAL;

-- ---- d.2  Total rental cost per Customer -------------------
PROMPT === FN_TOTAL_CUSTOMER_COST ===
SELECT FN_TOTAL_CUSTOMER_COST(1) AS CUST_1,
       FN_TOTAL_CUSTOMER_COST(3) AS CUST_3,
       FN_TOTAL_CUSTOMER_COST(4) AS CUST_4,   -- 0: his rental is CANCELLED
       FN_TOTAL_CUSTOMER_COST(99) AS CUST_99  -- 0: customer does not exist
FROM   DUAL;

-- same function over every customer
COLUMN NAME FORMAT A18
SELECT c.CustomerID, c.Name, FN_TOTAL_CUSTOMER_COST(c.CustomerID) AS TOTAL_SPENT
FROM   CUSTOMERS c
ORDER  BY c.CustomerID;

-- ---- d.3  Most rented Car ----------------------------------
PROMPT === FN_MOST_RENTED_CAR ===
SELECT FN_MOST_RENTED_CAR AS MOST_RENTED_MODEL FROM DUAL;
