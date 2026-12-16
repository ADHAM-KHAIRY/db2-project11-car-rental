# Project brief - Oracle Database 2, Project 11: Car Rental System

## What this is

A university practical project on Oracle Database. It is graded out of 15: twelve marks
for eleven criteria labelled (a) to (k), and three more for an individual oral question
that each student answers alone in front of the instructor.

The author of these scripts has to defend every line of them in that oral discussion.
The instructor can point at any line and ask why it is written that way.

## The schema

Three given tables plus one log table added for part (k):

- CARS (CarID PK, Model, Category, DailyRate) - reference table
- CUSTOMERS (CustomerID PK, Name, Phone UNIQUE) - reference table
- RENTALS (RentalID PK, CarID FK, CustomerID FK, RentalDate, ReturnDate, Cost, Status)
  - this is the transaction table, the centre of the whole project
- RENTALS_LOG (LogID PK, RentalID, ActionType, ActionTime TIMESTAMP) - audit log

## The business rules

- ReturnDate is NOT NULL and must be greater than RentalDate.
- Cost = CEIL(ReturnDate - RentalDate) * DailyRate. Any partial day counts as a full day.
- Status is one of ACTIVE, RETURNED, CANCELLED. A cancelled rental never blocks a car
  and is ignored by all the functions.
- Two rentals overlap when: existing.RentalDate < new.ReturnDate
  AND existing.ReturnDate > new.RentalDate.

## The four database accounts and why they exist

- MANAGER_ROLE: a custom role holding CREATE SESSION, CREATE USER, ALTER USER,
  GRANT ANY PRIVILEGE and SELECT on SYS.V_$SESSION.
- MANAGER_USER: receives everything through the role. Role privileges are enough here
  because the Manager only runs plain SQL statements.
- USER1: owns every object. Its system privileges are granted DIRECTLY, not through a
  role, because PL/SQL objects - functions, procedures, triggers, views - are compiled
  against direct grants only. A privilege held through a role is invisible to them.
- USER2: data entry only. Owns nothing. Receives object privileges from USER1.

Two privilege chains are demonstrated on purpose:
- ADMIN OPTION: USER1 receives CREATE SESSION WITH ADMIN OPTION and passes it to USER2.
  ADMIN OPTION is for system privileges.
- GRANT OPTION: USER2 receives SELECT on CARS WITH GRANT OPTION and passes it to
  MANAGER_USER. GRANT OPTION is for object privileges.

## The eleven graded criteria

- (a) users, roles and privileges, proved in the data dictionary - 2 marks
- (b) tables, constraints, sequences, reference data - 1 mark
- (c) ALTER USER by the Manager, then username, SID and SERIAL# of the session - 0.5
- (d) three functions - 1.5 marks
- (e) the stored procedure CREATE_RENTAL with its validations - 1.5 marks
- (f) a report block: cursor FOR LOOP with IF / ELSIF - 1 mark
- (g) one extra joined query - 0.5 marks
- (h) two views, DETAILS and SUMMARY - 1 mark
- (i) a blocking demonstration across three sessions - 1 mark
- (j) a deadlock demonstration ending in ORA-00060 - 1 mark
- (k) a trigger writing into the log table - 1 mark

## Points the instructor is most likely to ask about

1. Why USER1's privileges are direct while the Manager's come through a role.
2. The difference between ADMIN OPTION and GRANT OPTION.
3. Why the procedure does not COMMIT inside itself, and who commits instead.
4. How the overlap condition works, and why a CANCELLED rental does not block a car.
5. Why the functions wrap their aggregates in NVL, and what they return when nothing
   matches.
6. How the tie-break in FN_MOST_RENTED_CAR works: ORDER BY COUNT(*) DESC, CarID ASC
   combined with ROWNUM = 1.
7. Why USER2 needs no privilege at all on RENTALS_LOG: a trigger runs with the rights of
   its owner, which is USER1.
8. Why LogID in the log can show gaps: a sequence is never rolled back, so the deadlock
   demonstration consumes numbers that are never used.
9. In blocking: which session is the blocker, which is the waiter, and how V$SESSION
   proves it through EVENT and BLOCKING_SESSION.
10. In a deadlock: why Oracle rolls back only the failed statement and not the whole
    transaction, and why both sessions must then issue ROLLBACK themselves.
11. Why CEIL is used for the day count instead of ROUND or TRUNC.
12. Why USER2 is given SELECT on the sequence SEQ_RENTAL.

## Sample data chosen on purpose

Six cars across four categories, six customers, six rentals loaded by USER2.
Car 1 is rented twice so it is the most rented car. Car 6 is never rented, so the
procedure has a car that is free for a successful call. Car 3 is busy for all of
10 to 15 November, so a request inside that window raises the overlap error. Car 5's
only rental is CANCELLED, which proves a cancelled rental does not block the car.
