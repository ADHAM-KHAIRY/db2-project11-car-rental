# What every file in this repo does

Read top to bottom; the SQL files are listed in the order they run.

## reset_all.sql

Run as SYS, only when you want to rebuild from nothing. Drops USER2, USER1,
MANAGER_USER and MANAGER_ROLE. Dropping a user CASCADE takes every table, sequence,
view, function, procedure and trigger that user owns with it, so four statements undo
the whole project. On a database that has never run the project it reports ORA-01918 and
ORA-01919, which only mean there was nothing to drop.

## 00_dba_setup.sql - part (a)

Run as SYS. Creates MANAGER_ROLE and grants it the five privileges the project
specifies: CREATE SESSION, CREATE USER, ALTER USER, GRANT ANY PRIVILEGE, and SELECT on
SYS.V_$SESSION. Then creates MANAGER_USER and grants it that role.

The Manager receives everything through a role, which works because the Manager only
runs plain SQL. SELECT_CATALOG_ROLE is granted as well so the Manager can read the DBA_*
views it is asked to verify its own grants in; a normal user cannot see them.

Ends with three data dictionary queries: DBA_SYS_PRIVS for the role's system privileges,
DBA_ROLE_PRIVS for the role grant, DBA_TAB_PRIVS for the privilege on V_$SESSION.

## 01_manager_setup.sql - part (a)

Run as MANAGER_USER. Creates USER1, the object owner, and USER2, data entry.

USER1's six system privileges are granted directly rather than through a role. This is
the single most important line of the file: a privilege held through a role is invisible
when Oracle compiles a function, procedure, trigger or view, so a role would let USER1
log in but fail to create any PL/SQL object.

CREATE SESSION is granted WITH ADMIN OPTION so USER1 can pass it on later. USER1 also
gets QUOTA UNLIMITED ON USERS, without which it could not store a single row. USER2 gets
no quota because it owns nothing.

## 02_user1_objects.sql - part (b)

Run as USER1. The schema.

First line of real work is GRANT CREATE SESSION TO USER2, which is the ADMIN OPTION
demonstration: USER1 can only grant this because it received it WITH ADMIN OPTION.

Creates four tables. CARS and CUSTOMERS are the reference tables, RENTALS is the
transaction table, RENTALS_LOG is the audit table part (k) needs. Every constraint is
named rather than left to Oracle, so the dictionary output is readable: PK_, NN_, CK_,
UQ_ and FK_ prefixes.

The constraints that carry marks are CK_RENT_DATES (ReturnDate > RentalDate),
CK_RENT_STATUS (the three allowed Status values), CK_RENT_COST and CK_CARS_RATE (both
greater than zero), and UQ_CUST_PHONE.

Then four sequences, six cars across four categories, and six customers. The last query
lists all 26 constraints from USER_CONSTRAINTS as proof.

## 03_user1_functions.sql - part (d)

Run as USER1. The three functions.

FN_AVG_RENTAL_COST takes a category and averages Cost over rentals of cars in it.
FN_TOTAL_CUSTOMER_COST sums Cost for one customer. Both wrap the aggregate in NVL so
they return 0 instead of NULL when nothing matches, and both exclude CANCELLED rentals.

FN_MOST_RENTED_CAR returns the Model of the car with the most non-cancelled rentals. The
tie-break is ORDER BY COUNT(*) DESC, CarID ASC inside an inline view with ROWNUM = 1
outside it, which picks the smallest CarID when two cars are level. It returns NULL
through a NO_DATA_FOUND handler if the table is empty.

## 04_user1_procedure.sql - part (e)

Run as USER1. CREATE_RENTAL(p_car_id, p_customer_id, p_rental_date, p_return_date).

Validations run in this order, each with its own error code:

- -20003 if the return date is not later than the rental date
- -20002 if the car does not exist, raised from the NO_DATA_FOUND handler of the SELECT
  that also fetches DailyRate
- -20002 if the customer does not exist
- -20001 if a non-cancelled rental of that car overlaps the requested dates

The overlap test is RentalDate < p_return_date AND ReturnDate > p_rental_date, with
Status <> 'CANCELLED' so a cancelled rental never blocks a car.

If everything passes it computes days as CEIL(p_return_date - p_rental_date), so any
part of a day counts as a whole one, multiplies by DailyRate, and inserts with Status
ACTIVE. The procedure never commits. The caller does.

## 05_user1_views.sql - part (h)

Run as USER1. V_RENTALS_DETAILS joins RENTALS to CARS and CUSTOMERS and adds a
Rental_Days column. V_RENTALS_SUMMARY counts rentals and totals Cost per category, using
a LEFT JOIN with the CANCELLED filter in the join condition rather than in WHERE, so a
category with no live rentals still appears with a zero.

## 06_user1_trigger.sql - part (k)

Run as USER1. TRG_RENTALS_LOG, AFTER INSERT OR UPDATE ON RENTALS FOR EACH ROW. The
INSERTING and UPDATING predicates decide which word goes into ActionType.

A trigger runs with the rights of its owner, which is why USER2 can insert into RENTALS
and have a row appear in RENTALS_LOG without holding any privilege on that table.

## 07_user1_grants.sql - part (a)

Run as USER1. Every object privilege USER2 receives.

SELECT on all three tables; INSERT and UPDATE on RENTALS for parts (i) and (j); UPDATE on
CARS for the deadlock; EXECUTE on CREATE_RENTAL; SELECT on SEQ_RENTAL so USER2 can
generate its own RentalID values; SELECT on both views.

SELECT on CARS is granted WITH GRANT OPTION, which USER2 uses in the next file. Nothing
is granted on RENTALS_LOG, on purpose.

Ends with USER_TAB_PRIVS_MADE and USER_SYS_PRIVS as proof.

## 08_user2_inserts.sql - part (a)

Run as USER2, password User2#123 at this point. Inserts six rentals, each with the Cost
arithmetic shown in the comment above it.

The data is deliberate. Car 1 is rented twice so it wins FN_MOST_RENTED_CAR. Car 6 is
never rented so the procedure has a free car for a successful call. Car 3 is busy from 10
to 15 November so the overlap error can be triggered. Car 5's only rental is CANCELLED so
the same dates can be booked again, proving cancelled rentals do not block.

Then USER_TAB_PRIVS_RECD shows what USER2 received, and USER2 re-grants SELECT on
USER1.CARS to MANAGER_USER. That re-grant is the GRANT OPTION demonstration and it only
works because of the WITH GRANT OPTION in file 07.

## 09_manager_alter_user.sql - part (c)

Run as MANAGER_USER, both halves in one session. Changes USER2's password to User2#456,
locks and then unlocks the account, and sets a 10M quota. Then queries V$SESSION filtered
by SYS_CONTEXT('USERENV','SID') to show the current session's username, SID and SERIAL#.

Remember the password change: every later file that connects as USER2 uses User2#456.

## 10_test_functions.sql - part (d)

Run as USER1. Calls each function with SELECT fn(...) FROM dual, including the cases that
must return 0: a category whose only rental is cancelled, a category that does not exist,
a customer whose rental is cancelled, and a customer id that does not exist. Also runs
FN_TOTAL_CUSTOMER_COST across all six customers.

## 11_test_procedure.sql - part (e)

Run as USER1. One successful call and one failing call per rule, each in its own
anonymous block that commits or rolls back itself, which is what proves the procedure
leaves the transaction to its caller.

Two successes: a free car, and a car whose only rental is cancelled. Three failures:
ORA-20003, ORA-20001 and ORA-20002. Each failing block catches the exception and prints
SQLERRM so the demonstration continues instead of stopping.

## 12_report_block.sql - part (f)

Run as USER1. An anonymous block with a cursor FOR LOOP over one joined query, printing
every rental with DBMS_OUTPUT.PUT_LINE. An IF / ELSIF / ELSE turns Status into the label
On rent, Returned or Cancelled. Keeps a running count and a revenue total that skips
cancelled rentals. Needs SET SERVEROUTPUT ON, which is the first line.

## 13_extra_query.sql - part (g)

Run as USER1. One query: per category, how many cars exist, how many rentals, total days
rented, total revenue and average cost, ordered by revenue. It is an aggregate with a
days column, which is what keeps it from being a copy of View 1.

## 14_views_output.sql - part (h)

Run as USER1. SELECT * on both views with COLUMN formatting so the output fits the
screen. The views themselves are created in file 05; this file exists only to show their
contents after the data is loaded.

## 15_blocking_demo.sql - part (i)

Not a script to run in one go. Three windows, in order.

USER1 updates RENTALS row 3 and does not commit. USER2 updates the same row and hangs.
A third session, Manager or SYS, queries V$SESSION and shows USER2 with EVENT
'enq: TX - row lock contention' and BLOCKING_SESSION pointing at USER1's SID, while
USER1 has a NULL BLOCKING_SESSION, marking it as the blocker. USER1 then commits and
USER2's statement completes immediately.

## 16_deadlock_demo.sql - part (j)

Not a script to run in one go. Two windows, four steps, strict order.

USER1 locks a RENTALS row. USER2 locks a CARS row. USER1 then asks for the CARS row and
waits. USER2 asks for the RENTALS row, which closes the cycle, and within seconds one
session receives ORA-00060. Oracle rolls back only the statement that failed, not the
whole transaction, so both sessions still hold their first lock and both must ROLLBACK.
The last two queries show neither row changed.

## 17_trigger_demo_user2.sql - part (k)

Run as USER2 with the new password. One INSERT and one UPDATE on USER1.RENTALS, which
fire the trigger. USER2 cannot read the log table it just wrote to.

## 18_trigger_log_user1.sql - part (k)

Run as USER1. Reads RENTALS_LOG: the whole table, the two newest rows, and a count per
ActionType. LogID can show gaps because a sequence is never rolled back, so the deadlock
demo burns numbers that never reach a row.

## Documentation

- README.md - setup, accounts, run order, schema, the five additions to the given
  schema, the privilege map, the sample data and the expected results.
- TASKS.md - which of the six members owns which cover sheet criterion, the marks on it,
  and what that person must be able to explain in the discussion.
- FILES.md - this file.
- .gitignore - keeps SQL*Plus log files out of the repository.

## outputs/

The captured output of every script that can run unattended, one .txt per script,
produced by a full rebuild. Files 15 and 16 are absent because blocking and deadlock need
two or three live sessions typing in turn and cannot be captured from a single run.

Regenerate one with:

```bash
sqlplus -S USER1/User1#123@localhost:1521/FREEPDB1 @12_report_block.sql < /dev/null > outputs/12_report_block.txt
```

The `< /dev/null` matters. The scripts have no EXIT at the end, so without it sqlplus
finishes the work and then sits at the SQL> prompt waiting for input.

## notebooklm/

Sources for generating an audio walkthrough of the project. Not part of the submission.

- BRIEF.md - the project in prose: schema, rules, accounts, and the questions an
  instructor is most likely to ask.
- ALL_SCRIPTS.md - every script with line numbers.
- EP1 to EP5 - the same scripts split into five themed bundles.
- single/ - one file per script, for the deepest walkthroughs.
- Database-2_Projects_Ideas.pdf - the official project requirements.
