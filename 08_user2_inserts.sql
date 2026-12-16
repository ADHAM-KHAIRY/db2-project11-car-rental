-- ============================================================
-- FILE 08 : USER2 LOADS THE TRANSACTION TABLE  (part a, step 5)
-- RUN AS  : USER2
--           CONNECT USER2/User2#123@localhost:1521/FREEPDB1
-- ------------------------------------------------------------
-- 6 valid rows. Every row satisfies ReturnDate > RentalDate,
-- Cost = CEIL(ReturnDate - RentalDate) * DailyRate and points to
-- existing CARS / CUSTOMERS rows.
-- Direct INSERTs do NOT have to keep any counter in step; only
-- the stored procedure computes Cost by itself.
-- ============================================================

SET LINESIZE 200
SET PAGESIZE 100

-- Car 1 Toyota Corolla  300/day   4 days -> 1200
INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
VALUES (USER1.SEQ_RENTAL.NEXTVAL, 1, 1, DATE '2026-11-01', DATE '2026-11-05', 1200.00, 'RETURNED');

-- Car 2 Hyundai Elantra 400/day   3 days -> 1200
INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
VALUES (USER1.SEQ_RENTAL.NEXTVAL, 2, 2, DATE '2026-11-03', DATE '2026-11-06', 1200.00, 'RETURNED');

-- Car 3 Kia Sportage    600/day   5 days -> 3000   (still ACTIVE)
INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
VALUES (USER1.SEQ_RENTAL.NEXTVAL, 3, 3, DATE '2026-11-10', DATE '2026-11-15', 3000.00, 'ACTIVE');

-- Car 5 Mercedes C200  1500/day   2 days -> 3000   (CANCELLED: must not block the car)
INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
VALUES (USER1.SEQ_RENTAL.NEXTVAL, 5, 4, DATE '2026-11-12', DATE '2026-11-14', 3000.00, 'CANCELLED');

-- Car 4 Jeep Wrangler   850/day   5 days -> 4250   (still ACTIVE)
INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
VALUES (USER1.SEQ_RENTAL.NEXTVAL, 4, 5, DATE '2026-11-20', DATE '2026-11-25', 4250.00, 'ACTIVE');

-- Car 1 again           300/day   2 days ->  600   (makes car 1 the most rented one)
INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
VALUES (USER1.SEQ_RENTAL.NEXTVAL, 1, 6, DATE '2026-12-01', DATE '2026-12-03', 600.00, 'RETURNED');

COMMIT;

COLUMN STATUS FORMAT A10
SELECT RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status
FROM   USER1.RENTALS
ORDER  BY RentalID;

-- ---- privileges USER2 received -----------------------------
COLUMN OWNER FORMAT A10
COLUMN TABLE_NAME FORMAT A20
COLUMN PRIVILEGE FORMAT A12
COLUMN GRANTOR FORMAT A10

PROMPT === USER_TAB_PRIVS_RECD (what USER2 received) ===
SELECT OWNER, TABLE_NAME, GRANTOR, PRIVILEGE, GRANTABLE
FROM   USER_TAB_PRIVS_RECD
ORDER  BY TABLE_NAME, PRIVILEGE;

PROMPT === GRANT OPTION demo: USER2 passes SELECT on CARS on ===
-- works only because SELECT on CARS was granted WITH GRANT OPTION
GRANT SELECT ON USER1.CARS TO MANAGER_USER;

PROMPT === The re-granted privilege (grants whose GRANTOR is USER2) ===
-- NOTE: ALL_TAB_PRIVS names the owner column TABLE_SCHEMA (DBA_TAB_PRIVS uses OWNER)
COLUMN GRANTEE      FORMAT A14
COLUMN TABLE_SCHEMA FORMAT A12
COLUMN TABLE_NAME   FORMAT A14
SELECT GRANTEE, TABLE_SCHEMA, TABLE_NAME, PRIVILEGE, GRANTABLE
FROM   ALL_TAB_PRIVS
WHERE  GRANTOR = USER;
