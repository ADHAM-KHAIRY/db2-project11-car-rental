-- ============================================================
-- PROJECT 11 : CAR RENTAL SYSTEM
-- FILE 00 : DBA SETUP  (part a, step 1)
-- RUN AS  : SYS / SYSTEM  (connected to the PDB, not CDB$ROOT)
--           sqlplus sys/<pwd>@localhost:1521/FREEPDB1 as sysdba
-- ------------------------------------------------------------
-- If you must work in CDB$ROOT, prefix every user / role name
-- with C##  (C##MANAGER_USER, C##MANAGER_ROLE, C##USER1, ...).
-- ============================================================

SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100

-- Make sure we are in the PDB and not in the root container
SHOW CON_NAME

-- ---- clean-up (the 4 DROPs fail with ORA-01918 / ORA-01919
--      on a fresh database; ignore those errors) -------------
DROP USER USER2 CASCADE;
DROP USER USER1 CASCADE;
DROP USER MANAGER_USER CASCADE;
DROP ROLE MANAGER_ROLE;

-- ---- 1. the custom role ------------------------------------
CREATE ROLE MANAGER_ROLE;

GRANT CREATE SESSION      TO MANAGER_ROLE;
GRANT CREATE USER         TO MANAGER_ROLE;
GRANT ALTER USER          TO MANAGER_ROLE;
GRANT GRANT ANY PRIVILEGE TO MANAGER_ROLE;
GRANT SELECT ON SYS.V_$SESSION TO MANAGER_ROLE;

-- ---- 2. the Manager account --------------------------------
CREATE USER MANAGER_USER IDENTIFIED BY Manager#123
  DEFAULT TABLESPACE USERS
  TEMPORARY TABLESPACE TEMP;

ALTER USER MANAGER_USER QUOTA UNLIMITED ON USERS;

-- the Manager gets everything THROUGH THE ROLE (plain SQL only)
GRANT MANAGER_ROLE TO MANAGER_USER;

-- Addition to the schema of General Rules Section 2, explained:
-- the Manager is asked to VERIFY the privileges in the data
-- dictionary, and DBA_* views are not visible to a normal user.
-- SELECT_CATALOG_ROLE is a built-in role; role privileges are
-- enough because the Manager only runs plain SQL.
GRANT SELECT_CATALOG_ROLE TO MANAGER_USER;

-- ---- data dictionary proof (part a) ------------------------
COLUMN GRANTEE   FORMAT A18
COLUMN PRIVILEGE FORMAT A28
COLUMN OWNER     FORMAT A12
COLUMN TABLE_NAME FORMAT A14

PROMPT === System privileges of MANAGER_ROLE (DBA_SYS_PRIVS) ===
SELECT GRANTEE, PRIVILEGE, ADMIN_OPTION
FROM   DBA_SYS_PRIVS
WHERE  GRANTEE = 'MANAGER_ROLE'
ORDER  BY PRIVILEGE;

PROMPT === Role granted to the Manager (DBA_ROLE_PRIVS) ===
SELECT GRANTEE, GRANTED_ROLE, ADMIN_OPTION, DEFAULT_ROLE
FROM   DBA_ROLE_PRIVS
WHERE  GRANTEE = 'MANAGER_USER';

PROMPT === Object privilege held by the role (DBA_TAB_PRIVS) ===
SELECT GRANTEE, OWNER, TABLE_NAME, PRIVILEGE
FROM   DBA_TAB_PRIVS
WHERE  GRANTEE = 'MANAGER_ROLE';
