-- reset_all.sql - drop everything the project creates
-- Run as SYS before file 00 when you want to rebuild from scratch.
-- Dropping the users cascades to every table, sequence, view, function,
-- procedure and trigger they own, so nothing else needs dropping.
-- On a database that has never run the project these four statements raise
-- ORA-01918 / ORA-01919, which is the only time this script reports anything.

DROP USER USER2 CASCADE;
DROP USER USER1 CASCADE;
DROP USER MANAGER_USER CASCADE;
DROP ROLE MANAGER_ROLE;
