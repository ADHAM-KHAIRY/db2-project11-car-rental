-- ============================================================
-- FILE 17 : TRIGGER DEMONSTRATION - DML PART    (part k)
-- RUN AS  : USER2   (proves the trigger writes into USER1's log
--                    although USER2 has NO privilege on it)
--           CONNECT USER2/User2#456@localhost:1521/FREEPDB1
-- Then read the log with file 18 as USER1.
-- ============================================================

SET LINESIZE 200
SET PAGESIZE 100

-- ---- 1. one new INSERT -------------------------------------
INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
VALUES (USER1.SEQ_RENTAL.NEXTVAL, 2, 3, DATE '2026-12-26', DATE '2026-12-29', 1200.00, 'ACTIVE');

-- ---- 2. one UPDATE -----------------------------------------
UPDATE USER1.RENTALS
SET    Status = 'RETURNED'
WHERE  RentalID = 3;

COMMIT;

SELECT RentalID, CarID, CustomerID, Cost, Status
FROM   USER1.RENTALS
ORDER  BY RentalID;
