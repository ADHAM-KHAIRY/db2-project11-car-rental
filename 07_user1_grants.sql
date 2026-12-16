-- ============================================================
-- FILE 07 : OBJECT PRIVILEGES  USER1 -> USER2   (part a, step 4)
-- RUN AS  : USER1
-- ============================================================

SET LINESIZE 200
SET PAGESIZE 100

-- SELECT on every project table.
-- SELECT on the reference table CARS is given WITH GRANT OPTION
-- (at least one object privilege must carry it).
GRANT SELECT ON CARS      TO USER2 WITH GRANT OPTION;
GRANT SELECT ON CUSTOMERS TO USER2;
GRANT SELECT ON RENTALS   TO USER2;

-- INSERT + UPDATE on the transaction table (data entry, part i)
GRANT INSERT, UPDATE ON RENTALS TO USER2;

-- UPDATE on the reference table CARS -> needed for the deadlock (part j)
GRANT UPDATE ON CARS TO USER2;

-- EXECUTE on the stored procedure
GRANT EXECUTE ON CREATE_RENTAL TO USER2;

-- SELECT on the sequence so USER2 can generate RentalID values
-- for its own direct INSERTs (addition, explained).
GRANT SELECT ON SEQ_RENTAL TO USER2;

-- The views are handy for USER2 as well (optional)
GRANT SELECT ON V_RENTALS_DETAILS TO USER2;
GRANT SELECT ON V_RENTALS_SUMMARY TO USER2;

-- NOTE: no privilege is granted on RENTALS_LOG. The trigger is
--       owned by USER1 and runs with its owner's rights.

-- ---- data dictionary proof ---------------------------------
COLUMN GRANTEE   FORMAT A10
COLUMN TABLE_NAME FORMAT A20
COLUMN PRIVILEGE FORMAT A12
COLUMN GRANTOR   FORMAT A10

PROMPT === Privileges USER1 has GRANTED (USER_TAB_PRIVS_MADE) ===
SELECT GRANTEE, TABLE_NAME, PRIVILEGE, GRANTABLE
FROM   USER_TAB_PRIVS_MADE
ORDER  BY TABLE_NAME, PRIVILEGE;

PROMPT === System privileges of USER1 (USER_SYS_PRIVS) ===
SELECT PRIVILEGE, ADMIN_OPTION FROM USER_SYS_PRIVS ORDER BY PRIVILEGE;
