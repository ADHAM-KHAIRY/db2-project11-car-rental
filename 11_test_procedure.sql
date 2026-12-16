-- ============================================================
-- FILE 11 : TESTING CREATE_RENTAL               (part e)
-- RUN AS  : USER1   (USER2 may run it too: it has EXECUTE,
--                    then call USER1.CREATE_RENTAL(...) )
-- ------------------------------------------------------------
-- One successful call and one failing call PER RULE.
-- The procedure never commits; each block below commits or
-- rolls back itself.
-- ============================================================

SET SERVEROUTPUT ON
SET LINESIZE 200

PROMPT ================ 1) SUCCESS : free car ================
BEGIN
  -- car 6 (Nissan Sunny, 250/day) has no rental at all
  CREATE_RENTAL(6, 1, DATE '2026-12-20', DATE '2026-12-24');  -- 4 days -> 1000
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('OK - rental inserted and committed.');
END;
/

PROMPT ======= 2) SUCCESS : CANCELLED rental never blocks ======
BEGIN
  -- car 5 has a CANCELLED rental 2026-11-12 .. 2026-11-14,
  -- so exactly the same period must be accepted
  CREATE_RENTAL(5, 2, DATE '2026-11-12', DATE '2026-11-14');  -- 2 days -> 3000
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('OK - cancelled rental did not block the car.');
END;
/

PROMPT ========= 3) FAIL -20003 : ReturnDate <= RentalDate =====
BEGIN
  CREATE_RENTAL(6, 1, DATE '2026-12-20', DATE '2026-12-20');
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
END;
/

PROMPT ========= 4) FAIL -20001 : overlapping rental ===========
BEGIN
  -- car 3 is ACTIVE from 2026-11-10 to 2026-11-15
  CREATE_RENTAL(3, 2, DATE '2026-11-12', DATE '2026-11-14');
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
END;
/

PROMPT ========= 5) FAIL -20002 : car / customer missing =======
BEGIN
  CREATE_RENTAL(999, 1, DATE '2026-12-26', DATE '2026-12-28');
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
END;
/

BEGIN
  CREATE_RENTAL(6, 999, DATE '2026-12-26', DATE '2026-12-28');
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
END;
/

PROMPT ================ RENTALS after the tests ===============
COLUMN STATUS FORMAT A10
SELECT RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status
FROM   RENTALS ORDER BY RentalID;
