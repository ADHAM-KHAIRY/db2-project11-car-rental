-- ============================================================
-- FILE 12 : REPORT / PROCESSING BLOCK           (part f)
-- RUN AS  : USER1
-- ------------------------------------------------------------
-- Cursor FOR LOOP over ONE joined query, DBMS_OUTPUT.PUT_LINE
-- for every record, IF / ELSIF / ELSE for the status label:
--   ACTIVE -> 'On rent', RETURNED -> 'Returned',
--   CANCELLED -> 'Cancelled'
-- ============================================================

SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200

DECLARE
  v_label   VARCHAR2(20);
  v_count   PLS_INTEGER := 0;
  v_revenue NUMBER := 0;
BEGIN
  DBMS_OUTPUT.PUT_LINE(RPAD('-', 106, '-'));
  DBMS_OUTPUT.PUT_LINE(
       RPAD('CUSTOMER', 18) || RPAD('CAR MODEL', 18) || RPAD('CATEGORY', 10)
    || RPAD('RENTAL', 12)   || RPAD('RETURN', 12)
    || LPAD('COST', 12)     || '  ' || 'STATUS');
  DBMS_OUTPUT.PUT_LINE(RPAD('-', 106, '-'));

  FOR rec IN (
      SELECT cu.Name        AS customer_name,
             ca.Model       AS car_model,
             ca.Category    AS car_category,
             r.RentalDate,
             r.ReturnDate,
             r.Cost,
             r.Status
      FROM   RENTALS   r
             JOIN CARS      ca ON ca.CarID      = r.CarID
             JOIN CUSTOMERS cu ON cu.CustomerID = r.CustomerID
      ORDER  BY r.RentalID )
  LOOP
    IF rec.Status = 'ACTIVE' THEN
      v_label := 'On rent';
    ELSIF rec.Status = 'RETURNED' THEN
      v_label := 'Returned';
    ELSIF rec.Status = 'CANCELLED' THEN
      v_label := 'Cancelled';
    ELSE
      v_label := 'Unknown';
    END IF;

    DBMS_OUTPUT.PUT_LINE(
         RPAD(rec.customer_name, 18)
      || RPAD(rec.car_model, 18)
      || RPAD(rec.car_category, 10)
      || RPAD(TO_CHAR(rec.RentalDate, 'DD-MON-YY'), 12)
      || RPAD(TO_CHAR(rec.ReturnDate, 'DD-MON-YY'), 12)
      || LPAD(TO_CHAR(rec.Cost, '99999990.99'), 12)
      || '  ' || v_label);

    v_count := v_count + 1;
    IF rec.Status <> 'CANCELLED' THEN
      v_revenue := v_revenue + rec.Cost;
    END IF;
  END LOOP;

  DBMS_OUTPUT.PUT_LINE(RPAD('-', 106, '-'));
  DBMS_OUTPUT.PUT_LINE('Rentals listed : ' || v_count);
  DBMS_OUTPUT.PUT_LINE('Revenue (cancelled excluded) : ' || TO_CHAR(v_revenue, '99999990.99'));
END;
/
