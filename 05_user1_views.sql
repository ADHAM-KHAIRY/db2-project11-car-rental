-- ============================================================
-- FILE 05 : THE 2 VIEWS                         (part h)
-- RUN AS  : USER1
-- ============================================================

SET LINESIZE 200
SET PAGESIZE 100

-- ---- h.1  V_RENTALS_DETAILS --------------------------------
-- Rentals with Customer Name, Car Model, Category and number of days
CREATE OR REPLACE VIEW V_RENTALS_DETAILS AS
SELECT r.RentalID,
       cu.Name          AS Customer_Name,
       ca.Model         AS Car_Model,
       ca.Category      AS Car_Category,
       r.RentalDate,
       r.ReturnDate,
       CEIL(r.ReturnDate - r.RentalDate) AS Rental_Days,
       r.Cost,
       r.Status
FROM   RENTALS   r
       JOIN CARS      ca ON ca.CarID      = r.CarID
       JOIN CUSTOMERS cu ON cu.CustomerID = r.CustomerID;

-- ---- h.2  V_RENTALS_SUMMARY --------------------------------
-- number of rentals and total Cost per Car Category
CREATE OR REPLACE VIEW V_RENTALS_SUMMARY AS
SELECT ca.Category          AS Car_Category,
       COUNT(r.RentalID)    AS Rentals_Count,
       NVL(SUM(r.Cost), 0)  AS Total_Cost
FROM   CARS ca
       LEFT JOIN RENTALS r ON r.CarID = ca.CarID
                          AND r.Status <> 'CANCELLED'
GROUP  BY ca.Category;

COLUMN VIEW_NAME FORMAT A22
SELECT VIEW_NAME FROM USER_VIEWS ORDER BY VIEW_NAME;

-- SELECT * on both views is shown in file 14, after USER2 has
-- loaded the transaction table.
