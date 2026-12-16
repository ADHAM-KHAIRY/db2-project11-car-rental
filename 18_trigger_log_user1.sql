-- ============================================================
-- FILE 18 : TRIGGER LOG CONTENTS                (part k)
-- RUN AS  : USER1   (the owner of RENTALS_LOG)
--           CONNECT USER1/User1#123@localhost:1521/FREEPDB1
-- ============================================================

SET LINESIZE 200
SET PAGESIZE 100
COLUMN ACTIONTYPE FORMAT A10
COLUMN ACTIONTIME FORMAT A32

PROMPT === RENTALS_LOG : every INSERT and UPDATE on RENTALS ===
SELECT LogID, RentalID, ActionType, ActionTime
FROM   RENTALS_LOG
ORDER  BY LogID;

PROMPT === the two rows written by file 17 (the newest ones) ===
SELECT LogID, RentalID, ActionType, ActionTime
FROM   RENTALS_LOG
ORDER  BY LogID DESC
FETCH FIRST 2 ROWS ONLY;

PROMPT === count per action type ===
SELECT ActionType, COUNT(*) AS Rows_Logged
FROM   RENTALS_LOG
GROUP  BY ActionType;
