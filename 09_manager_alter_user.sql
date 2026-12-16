-- ============================================================
-- FILE 09 : ALTER USER + SESSION INFO           (part c)
-- RUN AS  : MANAGER_USER   (same session for both steps)
--           CONNECT MANAGER_USER/Manager#123@localhost:1521/FREEPDB1
-- ============================================================

SET LINESIZE 200
SET PAGESIZE 100

-- ---- 1. the Manager modifies USER2 -------------------------
-- (a) change the password
ALTER USER USER2 IDENTIFIED BY User2#456;

-- (b) lock, then UNLOCK again - USER2 must not stay locked
ALTER USER USER2 ACCOUNT LOCK;
ALTER USER USER2 ACCOUNT UNLOCK;

-- (c) change the quota
ALTER USER USER2 QUOTA 10M ON USERS;

PROMPT === USER2 after the change (DBA_USERS) ===
COLUMN USERNAME FORMAT A12
COLUMN ACCOUNT_STATUS FORMAT A16
COLUMN DEFAULT_TABLESPACE FORMAT A16
SELECT USERNAME, ACCOUNT_STATUS, DEFAULT_TABLESPACE
FROM   DBA_USERS
WHERE  USERNAME = 'USER2';

PROMPT === Quota of USER2 (DBA_TS_QUOTAS) ===
SELECT USERNAME, TABLESPACE_NAME, MAX_BYTES
FROM   DBA_TS_QUOTAS
WHERE  USERNAME = 'USER2';

-- ---- 2. current session: username, SID, SERIAL# ------------
PROMPT === Current session (V$SESSION filtered by SYS_CONTEXT) ===
COLUMN USERNAME FORMAT A14
COLUMN PROGRAM  FORMAT A24
SELECT USERNAME, SID, SERIAL#, PROGRAM
FROM   V$SESSION
WHERE  SID = SYS_CONTEXT('USERENV','SID');

-- NOTE: the new password of USER2 is User2#456 from now on.
