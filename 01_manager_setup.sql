-- ============================================================
-- FILE 01 : MANAGER CREATES USER1 AND USER2   (part a, step 2)
-- RUN AS  : MANAGER_USER
--           CONNECT MANAGER_USER/Manager#123@localhost:1521/FREEPDB1
-- ============================================================

SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100

-- ---- 1. the two project accounts ---------------------------
CREATE USER USER1 IDENTIFIED BY User1#123
  DEFAULT TABLESPACE USERS
  TEMPORARY TABLESPACE TEMP;

CREATE USER USER2 IDENTIFIED BY User2#123
  DEFAULT TABLESPACE USERS
  TEMPORARY TABLESPACE TEMP;

-- ---- 2. direct system privileges for USER1 (object owner) --
-- DIRECT grants, not through a role: PL/SQL objects (functions,
-- procedure, trigger, views) need direct privileges.
GRANT CREATE SESSION TO USER1 WITH ADMIN OPTION;
GRANT CREATE TABLE     TO USER1;
GRANT CREATE SEQUENCE  TO USER1;
GRANT CREATE VIEW      TO USER1;
GRANT CREATE PROCEDURE TO USER1;
GRANT CREATE TRIGGER   TO USER1;

-- ---- 3. quota so USER1 can actually store segments ---------
ALTER USER USER1 QUOTA UNLIMITED ON USERS;

-- USER2 only types DML, it owns nothing -> no quota needed.

-- ---- data dictionary proof ---------------------------------
COLUMN GRANTEE   FORMAT A10
COLUMN PRIVILEGE FORMAT A28

PROMPT === System privileges granted to USER1 / USER2 ===
SELECT GRANTEE, PRIVILEGE, ADMIN_OPTION
FROM   DBA_SYS_PRIVS
WHERE  GRANTEE IN ('USER1','USER2')
ORDER  BY GRANTEE, PRIVILEGE;
