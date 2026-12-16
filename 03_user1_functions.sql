-- ============================================================
-- FILE 03 : THE 3 FUNCTIONS            (part d)
-- RUN AS  : USER1
-- ------------------------------------------------------------
-- Rules applied: averages / totals return NUMBER and return 0
-- when no row matches (NVL); CANCELLED rentals are ignored.
-- ============================================================

SET SERVEROUTPUT ON
SET LINESIZE 200

-- ---- d.1  Average Rental Cost for a given Car Category -----
CREATE OR REPLACE FUNCTION FN_AVG_RENTAL_COST (p_category IN VARCHAR2)
RETURN NUMBER
IS
  v_avg NUMBER;
BEGIN
  SELECT NVL(AVG(r.Cost), 0)
  INTO   v_avg
  FROM   RENTALS r
         JOIN CARS c ON c.CarID = r.CarID
  WHERE  UPPER(c.Category) = UPPER(TRIM(p_category))
  AND    r.Status <> 'CANCELLED';

  RETURN ROUND(v_avg, 2);
END FN_AVG_RENTAL_COST;
/

-- ---- d.2  Total rental cost for a given Customer -----------
CREATE OR REPLACE FUNCTION FN_TOTAL_CUSTOMER_COST (p_customer_id IN NUMBER)
RETURN NUMBER
IS
  v_total NUMBER;
BEGIN
  SELECT NVL(SUM(r.Cost), 0)
  INTO   v_total
  FROM   RENTALS r
  WHERE  r.CustomerID = p_customer_id
  AND    r.Status <> 'CANCELLED';

  RETURN ROUND(v_total, 2);
END FN_TOTAL_CUSTOMER_COST;
/

-- ---- d.3  Most rented Car : returns its Model --------------
--          ties are broken by the smallest CarID
CREATE OR REPLACE FUNCTION FN_MOST_RENTED_CAR
RETURN VARCHAR2
IS
  v_model CARS.Model%TYPE;
BEGIN
  SELECT Model
  INTO   v_model
  FROM ( SELECT c.CarID, c.Model, COUNT(*) AS Rentals_Count
         FROM   CARS c
                JOIN RENTALS r ON r.CarID = c.CarID
         WHERE  r.Status <> 'CANCELLED'
         GROUP  BY c.CarID, c.Model
         ORDER  BY COUNT(*) DESC, c.CarID ASC )
  WHERE ROWNUM = 1;

  RETURN v_model;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RETURN NULL;          -- no rental in the table at all
END FN_MOST_RENTED_CAR;
/

SHOW ERRORS

PROMPT === Compiled objects ===
COLUMN OBJECT_NAME FORMAT A28
SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
FROM   USER_OBJECTS
WHERE  OBJECT_TYPE = 'FUNCTION'
ORDER  BY OBJECT_NAME;
