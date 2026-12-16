# reset_all.sql

This file has 11 lines. Every line is numbered on the left.
A complete walkthrough must cover all 11 lines in order.

```sql
  1 | -- reset_all.sql - drop everything the project creates
  2 | -- Run as SYS before file 00 when you want to rebuild from scratch.
  3 | -- Dropping the users cascades to every table, sequence, view, function,
  4 | -- procedure and trigger they own, so nothing else needs dropping.
  5 | -- On a database that has never run the project these four statements raise
  6 | -- ORA-01918 / ORA-01919, which is the only time this script reports anything.
  7 | 
  8 | DROP USER USER2 CASCADE;
  9 | DROP USER USER1 CASCADE;
 10 | DROP USER MANAGER_USER CASCADE;
 11 | DROP ROLE MANAGER_ROLE;
```
