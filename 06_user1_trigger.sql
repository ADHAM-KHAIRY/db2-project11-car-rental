-- ============================================================
-- FILE 06 : TRIGGER ON RENTALS -> RENTALS_LOG   (part k)
-- RUN AS  : USER1
-- ------------------------------------------------------------
-- AFTER INSERT OR UPDATE ... FOR EACH ROW, with the INSERTING /
-- UPDATING predicates. The trigger runs with its owner's rights,
-- so USER2 needs no privilege at all on RENTALS_LOG.
-- Created BEFORE the demonstrations (file 17).
-- ============================================================

SET SERVEROUTPUT ON

CREATE OR REPLACE TRIGGER TRG_RENTALS_LOG
AFTER INSERT OR UPDATE ON RENTALS
FOR EACH ROW
DECLARE
  v_action RENTALS_LOG.ActionType%TYPE;
BEGIN
  IF INSERTING THEN
    v_action := 'INSERT';
  ELSIF UPDATING THEN
    v_action := 'UPDATE';
  END IF;

  INSERT INTO RENTALS_LOG (LogID, RentalID, ActionType, ActionTime)
  VALUES (SEQ_RENTALS_LOG.NEXTVAL,
          NVL(:NEW.RentalID, :OLD.RentalID),
          v_action,
          SYSTIMESTAMP);
END TRG_RENTALS_LOG;
/

SHOW ERRORS

COLUMN TRIGGER_NAME FORMAT A20
SELECT TRIGGER_NAME, TRIGGER_TYPE, TRIGGERING_EVENT, STATUS
FROM   USER_TRIGGERS
WHERE  TABLE_NAME = 'RENTALS';
