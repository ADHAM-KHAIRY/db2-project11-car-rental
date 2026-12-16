# Task Split — Project 11, Car Rental System

Six members. The split follows the **grading criteria on the cover sheet** (12 marks),
not the file count. The Individual Question (3 marks) is answered by every student
separately during the discussion and is **not** part of this split.

| Member | Parts | Marks | Files |
|---|---|---|---|
| **Abdo** | A — Users, Roles & Privileges<br>B — Tables, Constraints & Data<br>J — Deadlock | **4.0** | `00`, `01`, `02`, `07`, `08`, `16` |
| **Seif** | D — Functions (3)<br>G — Additional SQL Query | 2.0 | `03`, `10`, `13` |
| **Belal** | I — Blocking<br>K — Trigger & Log Table | 2.0 | `06`, `15`, `17`, `18` |
| **Baraa** | F — Report Block<br>H — Views (2) | 2.0 | `05`, `12`, `14` |
| **Hamza** | E — Stored Procedure | 1.5 | `04`, `11` |
| **Adham** | C — ALTER USER + Session Info | 0.5 | `09` |

Total **12.0 / 12**

---

## Abdo — 4.0 marks

Owns the whole foundation. Everyone else's work sits on top of his files, so he runs first.

**A — Users, Roles & Privileges (2.0)** — `00_dba_setup.sql`, `01_manager_setup.sql`,
`07_user1_grants.sql`, `08_user2_inserts.sql`

* SYS creates `MANAGER_ROLE` with its 5 privileges and `MANAGER_USER`
* Manager creates USER1 and USER2; USER1 gets 6 system privileges **directly**
  (not through a role — PL/SQL objects require direct grants) plus a tablespace quota
* `CREATE SESSION` is granted to USER1 **WITH ADMIN OPTION**, and USER1 then passes it
  to USER2 — that is the ADMIN OPTION demonstration
* `SELECT ON CARS` is granted to USER2 **WITH GRANT OPTION**, and USER2 then re-grants it
  to MANAGER_USER — that is the GRANT OPTION demonstration
* Show the proof in `DBA_SYS_PRIVS`, `DBA_ROLE_PRIVS`, `USER_TAB_PRIVS_MADE`,
  `USER_TAB_PRIVS_RECD`, `ALL_TAB_PRIVS`

**B — Tables, Constraints & Data (1.0)** — `02_user1_objects.sql`

* 4 tables, 4 sequences, 26 constraints, reference data (6 cars, 6 customers)
* Be able to point at each constraint type: PK, FK, NOT NULL, CHECK, UNIQUE

**J — Deadlock (1.0)** — `16_deadlock_demo.sql`

* 2 sessions, 4 steps, lock order must be exact, ends in `ORA-00060`
* Needs one teammate at a second keyboard

**Be ready to explain:** why USER1's privileges are direct and the Manager's come
through a role; what ADMIN OPTION gives that GRANT OPTION does not; why Oracle rolls
back only the failed statement in a deadlock, not the whole transaction.

---

## Seif — 2.0 marks

**D — Functions (1.5)** — `03_user1_functions.sql`, tested in `10_test_functions.sql`

1. `FN_AVG_RENTAL_COST(category)` — average cost, `NVL` → 0 when nothing matches
2. `FN_TOTAL_CUSTOMER_COST(customer_id)` — total, `NVL` → 0
3. `FN_MOST_RENTED_CAR` — returns the **Model**, ties broken by smallest `CarID`

All three ignore `CANCELLED` rentals. Test every one with `SELECT fn(...) FROM dual`.

**G — Additional SQL Query (0.5)** — `13_extra_query.sql`

Car categories with number of rentals, total days rented and total revenue. Must not
simply repeat View 1 — it is an aggregate with a days column and a ranking.

**Be ready to explain:** why `NVL` is required; how the tie-break works
(`ORDER BY COUNT(*) DESC, CarID ASC` + `ROWNUM = 1`).

---

## Belal — 2.0 marks

**I — Blocking (1.0)** — `15_blocking_demo.sql`

3 sessions. USER1 updates a row without committing, USER2 updates the same row and
hangs, a third session proves it from `V$SESSION`: `EVENT = enq: TX - row lock
contention` and `BLOCKING_SESSION` pointing at USER1's SID. Label which session blocks
and which waits, then COMMIT and show the waiter finishing. **Needs 2 helpers.**

**K — Trigger & Log Table (1.0)** — `06_user1_trigger.sql`, `17`, `18`

`AFTER INSERT OR UPDATE ... FOR EACH ROW` using the `INSERTING` / `UPDATING` predicates,
writing into `RENTALS_LOG`. Demonstrate one new INSERT and one UPDATE appearing in the log.

**Be ready to explain:** why USER2 needs no privilege at all on `RENTALS_LOG` (the
trigger runs with its owner's rights); why `LogID` values can show gaps (a sequence is
never rolled back).

---

## Baraa — 2.0 marks

**F — Report Block (1.0)** — `12_report_block.sql`

`SET SERVEROUTPUT ON`, one Cursor FOR LOOP over a **single joined query**, one
`DBMS_OUTPUT.PUT_LINE` per record, and an IF / ELSIF / ELSE printing `On rent`,
`Returned`, `Cancelled`.

**H — Views (1.0)** — `05_user1_views.sql`, output in `14_views_output.sql`

* `V_RENTALS_DETAILS` — rentals with customer name, car model, category, number of days
* `V_RENTALS_SUMMARY` — number of rentals and total cost per car category

Show `SELECT *` on both.

**Be ready to explain:** why it is a cursor FOR LOOP and not a plain SELECT; why the
summary view uses a LEFT JOIN that excludes cancelled rentals.

---

## Hamza — 1.5 marks

**E — Stored Procedure (1.5)** — `04_user1_procedure.sql`, tested in `11_test_procedure.sql`

`CREATE_RENTAL(p_car_id, p_customer_id, p_rental_date, p_return_date)`:

| Code | Condition |
|---|---|
| `-20003` | `p_return_date <= p_rental_date` |
| `-20001` | a non-cancelled rental of that car overlaps the requested dates |
| `-20002` | car or customer does not exist (extra validation) |

Otherwise insert with `Status = 'ACTIVE'` and
`Cost = CEIL(ReturnDate - RentalDate) * DailyRate`. The procedure **does not COMMIT** —
the calling block does. Demonstrate one success and one failure **per rule**.

**Be ready to explain:** the overlap condition
(`existing.RentalDate < new.ReturnDate AND existing.ReturnDate > new.RentalDate`) and
why a CANCELLED rental never blocks a car; why the procedure must not commit.

---

## Adham — 0.5 marks

**C — ALTER USER + Session Info (0.5)** — `09_manager_alter_user.sql`

The Manager runs `ALTER USER` on USER2 — change password, lock then **unlock** (never
leave USER2 locked), change quota — then in the **same session** displays the current
session's username, SID and SERIAL# from `V$SESSION` filtered by
`SYS_CONTEXT('USERENV','SID')`.

Note: after this script USER2's password is **`User2#456`**. Tell the others.

**Be ready to explain:** why `SYS_CONTEXT('USERENV','SID')` returns this session and not
another; what SERIAL# is for.

---

## Rules for everyone

1. **Run order is fixed.** Abdo's `00`, `01`, `02` must run before anyone can test
   anything. Then `03` → `18` in numeric order.
2. **I and J need more than one person.** Blocking = 3 sessions, deadlock = 2. Whoever
   is free sits in as the second or third session.
3. **The Individual Question is 3 marks each and is not split.** Everyone reads the whole
   `README.md`, including the parts they did not write. Marks are lost individually here.
4. Do not edit someone else's file without telling them — the scripts depend on each
   other's object names and data.
