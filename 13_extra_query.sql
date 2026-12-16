-- ============================================================
-- FILE 13 : ADDITIONAL SQL QUERY                (part g)
-- RUN AS  : USER1
-- ------------------------------------------------------------
-- Car categories with: number of rentals, total days rented and
-- total revenue. It joins CARS and RENTALS and is NOT a copy of
-- V_RENTALS_DETAILS (that view is row-per-rental, this is an
-- aggregate per category with the days column and the ranking).
-- ============================================================

SET LINESIZE 200
SET PAGESIZE 100

COLUMN CAR_CATEGORY  FORMAT A12
COLUMN CARS_OWNED    FORMAT 999
COLUMN RENTALS_COUNT FORMAT 9999
COLUMN TOTAL_DAYS    FORMAT 99999
COLUMN TOTAL_REVENUE FORMAT 99999990.99
COLUMN AVG_COST      FORMAT 99999990.99

SELECT ca.Category                                        AS car_category,
       COUNT(DISTINCT ca.CarID)                           AS cars_owned,
       COUNT(r.RentalID)                                  AS rentals_count,
       NVL(SUM(CEIL(r.ReturnDate - r.RentalDate)), 0)     AS total_days,
       NVL(SUM(r.Cost), 0)                                AS total_revenue,
       NVL(ROUND(AVG(r.Cost), 2), 0)                      AS avg_cost
FROM   CARS ca
       LEFT JOIN RENTALS r ON r.CarID  = ca.CarID
                          AND r.Status <> 'CANCELLED'
GROUP  BY ca.Category
ORDER  BY total_revenue DESC;
