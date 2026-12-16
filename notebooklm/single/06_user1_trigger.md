# 06_user1_trigger.sql

This file has 35 lines. Every line is numbered on the left.
A complete walkthrough must cover all 35 lines in order.

```sql
  1 | -- File 06 - Trigger on RENTALS (part k)
  2 | -- Run as USER1
  3 | -- AFTER INSERT OR UPDATE ... FOR EACH ROW, with the INSERTING /
  4 | -- UPDATING predicates. The trigger runs with its owner's rights,
  5 | -- so USER2 needs no privilege at all on RENTALS_LOG.
  6 | -- Created BEFORE the demonstrations (file 17).
  7 | 
  8 | SET SERVEROUTPUT ON
  9 | 
 10 | CREATE OR REPLACE TRIGGER TRG_RENTALS_LOG
 11 | AFTER INSERT OR UPDATE ON RENTALS
 12 | FOR EACH ROW
 13 | DECLARE
 14 |   v_action RENTALS_LOG.ActionType%TYPE;
 15 | BEGIN
 16 |   IF INSERTING THEN
 17 |     v_action := 'INSERT';
 18 |   ELSIF UPDATING THEN
 19 |     v_action := 'UPDATE';
 20 |   END IF;
 21 | 
 22 |   INSERT INTO RENTALS_LOG (LogID, RentalID, ActionType, ActionTime)
 23 |   VALUES (SEQ_RENTALS_LOG.NEXTVAL,
 24 |           NVL(:NEW.RentalID, :OLD.RentalID),
 25 |           v_action,
 26 |           SYSTIMESTAMP);
 27 | END TRG_RENTALS_LOG;
 28 | /
 29 | 
 30 | SHOW ERRORS
 31 | 
 32 | COLUMN TRIGGER_NAME FORMAT A20
 33 | SELECT TRIGGER_NAME, TRIGGER_TYPE, TRIGGERING_EVENT, STATUS
 34 | FROM   USER_TRIGGERS
 35 | WHERE  TABLE_NAME = 'RENTALS';
```
