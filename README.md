# Project 11 — Car Rental System (Oracle, Database 2)

Transaction table: **RENTALS**. Reference tables: **CARS**, **CUSTOMERS**. Log table: **RENTALS_LOG**.

Target: Oracle 12c+. Connect to a **PDB**, not `CDB$ROOT`.
If you must work in the root container, prefix every user/role name with `C##`.

**Status: every part (a–k) was executed on a live Oracle 23ai Free database and works.**

---

## Environment used

Server — Oracle 23ai Free in Docker, service `FREEPDB1`:

```bash
docker run -d --name oracle-db -p 1521:1521 -e ORACLE_PASSWORD=Oracle#123 gvenzl/oracle-free:slim
docker logs -f oracle-db      # wait for "DATABASE IS READY TO USE"
docker start oracle-db        # after a reboot
```

Client — Oracle Instant Client 19.6 is installed but its libraries are not on the
loader path, which is what caused `libsqlplus.so: cannot open shared object file`.
These three lines were appended to `~/.zshrc`:

```bash
export ORACLE_HOME=/usr/lib/oracle/19.6/client64
export LD_LIBRARY_PATH=$ORACLE_HOME/lib:$LD_LIBRARY_PATH
export PATH=$ORACLE_HOME/bin:$PATH
```

Connect strings in the scripts use `localhost:1521/FREEPDB1`. On a lab machine with
XE, replace that with `XEPDB1`:  `sed -i 's/FREEPDB1/XEPDB1/g' *.sql README.md`

---

## Team

Work split by cover-sheet criteria is in [TASKS.md](TASKS.md).

---

## Accounts

| Account | Password | Role |
|---|---|---|
| SYS / SYSTEM | your own | DBA, creates the Manager + role |
| `MANAGER_USER` | `Manager#123` | creates USER1 / USER2, runs ALTER USER |
| `MANAGER_ROLE` | — | CREATE SESSION, CREATE USER, ALTER USER, GRANT ANY PRIVILEGE, SELECT on `SYS.V_$SESSION` |
| `USER1` | `User1#123` | object owner |
| `USER2` | `User2#123` → **`User2#456`** after file 09 | data entry |

---

## Run order

| # | File | Run as | Part |
|---|---|---|---|
| 00 | `00_dba_setup.sql` | SYS | a |
| 01 | `01_manager_setup.sql` | MANAGER_USER | a |
| 02 | `02_user1_objects.sql` | USER1 | b |
| 03 | `03_user1_functions.sql` | USER1 | d |
| 04 | `04_user1_procedure.sql` | USER1 | e |
| 05 | `05_user1_views.sql` | USER1 | h |
| 06 | `06_user1_trigger.sql` | USER1 | k |
| 07 | `07_user1_grants.sql` | USER1 | a |
| 08 | `08_user2_inserts.sql` | USER2 | a |
| 09 | `09_manager_alter_user.sql` | MANAGER_USER | c |
| 10 | `10_test_functions.sql` | USER1 | d |
| 11 | `11_test_procedure.sql` | USER1 | e |
| 12 | `12_report_block.sql` | USER1 | f |
| 13 | `13_extra_query.sql` | USER1 | g |
| 14 | `14_views_output.sql` | USER1 | h |
| 15 | `15_blocking_demo.sql` | 3 sessions | i |
| 16 | `16_deadlock_demo.sql` | 2 sessions | j |
| 17 | `17_trigger_demo_user2.sql` | USER2 | k |
| 18 | `18_trigger_log_user1.sql` | USER1 | k |

Files 00 and 02 start with `DROP` statements so they can be re-run; the drops fail
with ORA-01918 / ORA-00942 / ORA-02289 on a fresh database — ignore those errors.

**Files 15 and 16 must not be pasted as a whole.** They are step-by-step scripts for
2–3 separate SQL*Plus windows; each block says which window runs it.

Connect example:

```
sqlplus USER1/User1#123@localhost:1521/FREEPDB1
```

---

## Schema

```
CARS       (CarID PK, Model, Category, DailyRate)
CUSTOMERS  (CustomerID PK, Name, Phone UNIQUE)
RENTALS    (RentalID PK, CarID FK, CustomerID FK,
            RentalDate, ReturnDate, Cost, Status)
RENTALS_LOG(LogID PK, RentalID, ActionType, ActionTime TIMESTAMP)
```

Rules enforced:

* `ReturnDate` NOT NULL, `CHECK (ReturnDate > RentalDate)`
* `Cost = CEIL(ReturnDate - RentalDate) * DailyRate` (any partial day counts as one day)
* `Status IN ('ACTIVE','RETURNED','CANCELLED')`; CANCELLED rentals never block a car and
  are ignored by the functions
* overlap: `existing.RentalDate < new.ReturnDate AND existing.ReturnDate > new.RentalDate`
* money `NUMBER(10,2)`, `DailyRate > 0`, `Cost > 0`, Phone `VARCHAR2` + UNIQUE
* IDs from sequences `SEQ_CAR`, `SEQ_CUSTOMER`, `SEQ_RENTAL`, `SEQ_RENTALS_LOG`

## Additions to the given schema (all explained, nothing removed or renamed)

1. `RENTALS_LOG` + `SEQ_RENTALS_LOG` — required by part (k).
2. Sequences for the three PKs — required by General Rules, Section 3.
3. `SELECT_CATALOG_ROLE` granted to `MANAGER_USER` — the Manager is asked to verify the
   grants in `DBA_*` views, which a normal user cannot see.
4. `GRANT SELECT ON SEQ_RENTAL TO USER2` — USER2 needs it to generate `RentalID` for its
   own direct INSERTs.
5. Error `-20002` in `CREATE_RENTAL` for a non-existent car/customer, on top of the
   required `-20001` and `-20003`.

---

## Privileges

System privileges, directly to USER1 (PL/SQL objects need direct grants):
`CREATE SESSION WITH ADMIN OPTION`, `CREATE TABLE`, `CREATE SEQUENCE`, `CREATE VIEW`,
`CREATE PROCEDURE`, `CREATE TRIGGER`, plus `QUOTA UNLIMITED ON USERS`.

ADMIN OPTION demo: USER1 itself grants `CREATE SESSION` to USER2 (file 02).

Object privileges USER1 → USER2 (file 07):

| Object | Privilege |
|---|---|
| `CARS` | `SELECT` **WITH GRANT OPTION**, `UPDATE` (part j) |
| `CUSTOMERS` | `SELECT` |
| `RENTALS` | `SELECT`, `INSERT`, `UPDATE` (parts i, j) |
| `CREATE_RENTAL` | `EXECUTE` |
| `SEQ_RENTAL` | `SELECT` |
| both views | `SELECT` |

GRANT OPTION demo: in file 08 USER2 passes `SELECT ON USER1.CARS` on to `MANAGER_USER`.

No privilege on `RENTALS_LOG` is granted — the trigger is owned by USER1 and runs with
its owner's rights.

Dictionary proof: `DBA_SYS_PRIVS`, `DBA_ROLE_PRIVS`, `DBA_TAB_PRIVS`, `USER_SYS_PRIVS`,
`USER_TAB_PRIVS_MADE`, `USER_TAB_PRIVS_RECD`, `ALL_TAB_PRIVS`.

---

## Reference data

| CarID | Model | Category | DailyRate |
|---|---|---|---|
| 1 | Toyota Corolla | ECONOMY | 300 |
| 2 | Hyundai Elantra | SEDAN | 400 |
| 3 | Kia Sportage | SUV | 600 |
| 4 | Jeep Wrangler | SUV | 850 |
| 5 | Mercedes C200 | LUXURY | 1500 |
| 6 | Nissan Sunny | ECONOMY | 250 |

Customers 1–6. USER2 loads 6 rentals (file 08):

| RentalID | Car | Cust | Rental → Return | Days | Cost | Status |
|---|---|---|---|---|---|---|
| 1 | 1 | 1 | 01-NOV → 05-NOV | 4 | 1200 | RETURNED |
| 2 | 2 | 2 | 03-NOV → 06-NOV | 3 | 1200 | RETURNED |
| 3 | 3 | 3 | 10-NOV → 15-NOV | 5 | 3000 | ACTIVE |
| 4 | 5 | 4 | 12-NOV → 14-NOV | 2 | 3000 | **CANCELLED** |
| 5 | 4 | 5 | 20-NOV → 25-NOV | 5 | 4250 | ACTIVE |
| 6 | 1 | 6 | 01-DEC → 03-DEC | 2 | 600 | RETURNED |

Chosen so that: car 1 is the most rented car, car 6 is completely free (success call),
car 3 is busy in November (overlap error), and car 5's only rental is CANCELLED
(proves a cancelled rental does not block the car).

---

## Expected results of file 10 (functions, before the procedure tests)

```
FN_AVG_RENTAL_COST('SUV')      = 3625        (3000 + 4250) / 2
FN_AVG_RENTAL_COST('ECONOMY')  =  900        (1200 + 600) / 2
FN_AVG_RENTAL_COST('LUXURY')   =    0        its only rental is CANCELLED
FN_AVG_RENTAL_COST('TRUCK')    =    0        no such category
FN_TOTAL_CUSTOMER_COST(1)      = 1200
FN_TOTAL_CUSTOMER_COST(3)      = 3000
FN_TOTAL_CUSTOMER_COST(4)      =    0        CANCELLED rental ignored
FN_TOTAL_CUSTOMER_COST(99)     =    0        customer does not exist
FN_MOST_RENTED_CAR             = 'Toyota Corolla'
```

## Expected results of file 11 (procedure)

| Call | Result |
|---|---|
| car 6, 20-DEC → 24-DEC | OK, 4 × 250 = 1000, Status ACTIVE |
| car 5, 12-NOV → 14-NOV | OK — the CANCELLED rental does not block |
| car 6, 20-DEC → 20-DEC | `ORA-20003: Return date must be later than the rental date.` |
| car 3, 12-NOV → 14-NOV | `ORA-20001: Car 3 is already rented during the requested period.` |
| car 999 / customer 999 | `ORA-20002: ... does not exist.` |

---

## Grading map

| Criterion | Where |
|---|---|
| A — users, roles, privileges | 00, 01, 02 (ADMIN OPTION), 07, 08 (GRANT OPTION) |
| B — tables, constraints, data | 02 |
| C — ALTER USER + session info | 09 |
| D — 3 functions | 03 + 10 |
| E — stored procedure | 04 + 11 |
| F — report block | 12 |
| G — additional query | 13 |
| H — 2 views | 05 + 14 |
| I — blocking | 15 |
| J — deadlock | 16 |
| K — trigger + log | 06 + 17 + 18 |

---

## Verified output (live run)

* **a** — `DBA_SYS_PRIVS` / `DBA_ROLE_PRIVS` show the role and its 4 system privileges;
  `USER_TAB_PRIVS_RECD` shows USER2's 10 object privileges; the GRANT OPTION re-grant
  (`USER2` → `MANAGER_USER` on `USER1.CARS`) succeeds.
* **b** — 26 constraints created across the 4 tables.
* **c** — USER2 `ACCOUNT_STATUS = OPEN`, quota 10485760 bytes; session row returned,
  e.g. `MANAGER_USER / SID 57 / SERIAL# 5265`.
* **d** — SUV 3625, ECONOMY 900, LUXURY 0, unknown category 0; customer totals
  1200 / 3000 / 0 / 0; most rented car `Toyota Corolla`. Matches the table above.
* **e** — 2 successful calls (rentals 7 and 8) and ORA-20003 / ORA-20001 / ORA-20002
  raised exactly as designed.
* **f** — 8 rentals printed with labels On rent / Returned / Cancelled, revenue 14250.00.
* **g** — SUV 7250.00, LUXURY 3000.00, ECONOMY 2800.00, SEDAN 1200.00.
* **h** — both views return rows (8 detail rows, 4 summary rows).
* **i** — USER2 (SID 220) blocked by USER1 (SID 57),
  `EVENT = enq: TX - row lock contention`, `BLOCKING_SESSION = 57`; after USER1's
  COMMIT, USER2's update completes (Cost 3000 → 3150).
* **j** — `ORA-00060: deadlock detected while waiting for resource` raised in one of the
  two sessions; after both ROLLBACKs, `RENTALS.RentalID = 5` is back to Cost 4250 /
  Status ACTIVE and `CARS.CarID = 4` back to DailyRate 850.
* **k** — `RENTALS_LOG` holds one row per INSERT/UPDATE; file 17 adds exactly one
  INSERT row and one UPDATE row.

Note: `LogID` values can show gaps (e.g. 11 and 12 missing). A sequence is never rolled
back, so the deadlock demo consumes two numbers. That is normal Oracle behaviour, not a
bug in the trigger.
