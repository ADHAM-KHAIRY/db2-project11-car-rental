# Task Split

Split by the cover sheet criteria (12 marks). The Individual Question (3 marks) is
answered by each student alone in the discussion and is not split.

| Member | Parts | Marks | Files |
|---|---|---|---|
| Abdo | A, B, J | 4.0 | 00, 01, 02, 07, 08, 16 |
| Seif | D, G | 2.0 | 03, 10, 13 |
| Belal | I, K | 2.0 | 06, 15, 17, 18 |
| Baraa | F, H | 2.0 | 05, 12, 14 |
| Hamza | E | 1.5 | 04, 11 |
| Adham | C | 0.5 | 09 |

## Abdo

A - Users, roles, privileges (2.0). Role with 5 privileges, Manager, USER1, USER2.
USER1 gets its 6 system privileges directly, not through a role. CREATE SESSION is
granted WITH ADMIN OPTION and passed on to USER2. SELECT on CARS is granted WITH GRANT
OPTION and re-granted by USER2 to MANAGER_USER. Show the dictionary output.

B - Tables, constraints, data (1.0). 4 tables, 4 sequences, 26 constraints, 6 cars,
6 customers.

J - Deadlock (1.0). 2 sessions, 4 steps in order, ends in ORA-00060. Needs one helper.

Explain: why USER1's privileges are direct and the Manager's are not; ADMIN OPTION vs
GRANT OPTION; why only the failed statement rolls back.

## Seif

D - Functions (1.5). Average cost per category, total cost per customer, most rented
car returning the Model with ties by smallest CarID. All ignore CANCELLED, all return 0
on no match. Test each with SELECT fn(...) FROM dual.

G - Additional query (0.5). Categories with number of rentals, total days, total
revenue. Must not repeat View 1.

Explain: why NVL is needed; how the tie-break works.

## Belal

I - Blocking (1.0). USER1 updates without commit, USER2 updates the same row and waits,
a third session shows enq: TX - row lock contention and BLOCKING_SESSION. Then commit
and show the waiter finish. Needs 2 helpers.

K - Trigger and log (1.0). AFTER INSERT OR UPDATE FOR EACH ROW with INSERTING /
UPDATING, writing to RENTALS_LOG. Show one INSERT and one UPDATE in the log.

Explain: why USER2 needs no privilege on the log table; why LogID has gaps.

## Baraa

F - Report block (1.0). SERVEROUTPUT on, one cursor FOR LOOP over one joined query,
one PUT_LINE per row, IF / ELSIF printing On rent, Returned, Cancelled.

H - Views (1.0). V_RENTALS_DETAILS with customer name, model, category, days.
V_RENTALS_SUMMARY with count and total cost per category. Show SELECT * on both.

Explain: why a cursor loop and not a plain SELECT; why the summary view excludes
cancelled rentals.

## Hamza

E - Stored procedure (1.5). CREATE_RENTAL(p_car_id, p_customer_id, p_rental_date,
p_return_date):

- -20003 if return date <= rental date
- -20001 if a non-cancelled rental of that car overlaps
- -20002 if the car or customer does not exist

Otherwise insert with Status ACTIVE and Cost = CEIL(ReturnDate - RentalDate) *
DailyRate. No COMMIT inside; the calling block commits. One success and one failure per
rule.

Explain: the overlap condition; why a cancelled rental does not block; why the
procedure must not commit.

## Adham

C - ALTER USER and session info (0.5). Manager changes USER2's password, locks and
unlocks it, changes the quota, then in the same session shows username, SID and SERIAL#
from V$SESSION filtered by SYS_CONTEXT('USERENV','SID').

After this script USER2's password is User2#456. Tell the others.

Explain: why SYS_CONTEXT('USERENV','SID') returns this session; what SERIAL# is for.

## Notes

- Run order is fixed. Abdo runs 00, 01, 02 first, then 03 to 18 in order.
- I needs 3 sessions, J needs 2. Whoever is free sits in.
- The Individual Question is 3 marks each. Read the whole README, not only your part.
- Do not edit another member's file without telling them.
