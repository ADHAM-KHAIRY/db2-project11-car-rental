# Project 11 - Car Rental System

Oracle Database 2 practical project. Transaction table RENTALS, reference tables CARS
and CUSTOMERS, log table RENTALS_LOG.

Oracle 12c or later. Connect to a PDB, not CDB$ROOT. In the root container, prefix every
user and role name with C##.

Task split: [TASKS.md](TASKS.md)

## Setup

Database (Oracle 23ai Free in Docker, service FREEPDB1):

```bash
docker run -d --name oracle-db -p 1521:1521 -e ORACLE_PASSWORD=Oracle#123 gvenzl/oracle-free:slim
docker logs -f oracle-db     # wait for DATABASE IS READY TO USE
docker start oracle-db       # after a reboot
```

If sqlplus fails with `libsqlplus.so: cannot open shared object file`, the Instant
Client libraries are not on the loader path:

```bash
export ORACLE_HOME=/usr/lib/oracle/19.6/client64
export LD_LIBRARY_PATH=$ORACLE_HOME/lib:$LD_LIBRARY_PATH
export PATH=$ORACLE_HOME/bin:$PATH
```

Connect:

```bash
sqlplus USER1/User1#123@localhost:1521/FREEPDB1
```

On a lab machine running XE: `sed -i 's/FREEPDB1/XEPDB1/g' *.sql README.md`

## Accounts

| Account | Password | Purpose |
|---|---|---|
| SYS | your own | creates the role and the Manager |
| MANAGER_USER | Manager#123 | creates USER1 and USER2, runs ALTER USER |
| USER1 | User1#123 | object owner |
| USER2 | User2#123, then User2#456 after file 09 | data entry |

MANAGER_ROLE holds CREATE SESSION, CREATE USER, ALTER USER, GRANT ANY PRIVILEGE and
SELECT on SYS.V_$SESSION.

## Run order

| # | File | Run as | Part |
|---|---|---|---|
| 00 | 00_dba_setup.sql | SYS | a |
| 01 | 01_manager_setup.sql | MANAGER_USER | a |
| 02 | 02_user1_objects.sql | USER1 | b |
| 03 | 03_user1_functions.sql | USER1 | d |
| 04 | 04_user1_procedure.sql | USER1 | e |
| 05 | 05_user1_views.sql | USER1 | h |
| 06 | 06_user1_trigger.sql | USER1 | k |
| 07 | 07_user1_grants.sql | USER1 | a |
| 08 | 08_user2_inserts.sql | USER2 | a |
| 09 | 09_manager_alter_user.sql | MANAGER_USER | c |
| 10 | 10_test_functions.sql | USER1 | d |
| 11 | 11_test_procedure.sql | USER1 | e |
| 12 | 12_report_block.sql | USER1 | f |
| 13 | 13_extra_query.sql | USER1 | g |
| 14 | 14_views_output.sql | USER1 | h |
| 15 | 15_blocking_demo.sql | 3 sessions | i |
| 16 | 16_deadlock_demo.sql | 2 sessions | j |
| 17 | 17_trigger_demo_user2.sql | USER2 | k |
| 18 | 18_trigger_log_user1.sql | USER1 | k |

Files 00 and 02 begin with DROP statements so they can be re-run. On a fresh database
those drops raise ORA-01918, ORA-00942 or ORA-02289; ignore them.

Files 15 and 16 are not meant to be run as one script. They are step by step demos for
2 or 3 separate SQL*Plus windows, and each block says which window runs it.

## Schema

```
CARS        (CarID PK, Model, Category, DailyRate)
CUSTOMERS   (CustomerID PK, Name, Phone UNIQUE)
RENTALS     (RentalID PK, CarID FK, CustomerID FK,
             RentalDate, ReturnDate, Cost, Status)
RENTALS_LOG (LogID PK, RentalID, ActionType, ActionTime TIMESTAMP)
```

Rules:

- ReturnDate NOT NULL, CHECK (ReturnDate > RentalDate)
- Cost = CEIL(ReturnDate - RentalDate) * DailyRate; a partial day counts as one day
- Status IN ('ACTIVE','RETURNED','CANCELLED'). Cancelled rentals never block a car and
  are ignored by the functions
- Overlap: existing.RentalDate < new.ReturnDate AND existing.ReturnDate > new.RentalDate
- Money NUMBER(10,2), DailyRate > 0, Cost > 0, Phone VARCHAR2 and UNIQUE
- IDs from SEQ_CAR, SEQ_CUSTOMER, SEQ_RENTAL, SEQ_RENTALS_LOG

## Additions to the given schema

Nothing was removed or renamed. Five things were added:

1. RENTALS_LOG and SEQ_RENTALS_LOG, required by part (k).
2. Sequences for the three primary keys, required by General Rules section 3.
3. SELECT_CATALOG_ROLE for MANAGER_USER, so the Manager can read the DBA_* views it is
   asked to verify the grants in.
4. SELECT on SEQ_RENTAL for USER2, needed to generate RentalID in its own INSERTs.
5. Error -20002 in CREATE_RENTAL for a missing car or customer, besides the required
   -20001 and -20003.

## Privileges

USER1 gets its system privileges directly, not through a role, because PL/SQL objects
need direct grants: CREATE SESSION WITH ADMIN OPTION, CREATE TABLE, CREATE SEQUENCE,
CREATE VIEW, CREATE PROCEDURE, CREATE TRIGGER, plus QUOTA UNLIMITED ON USERS.

USER1 then grants CREATE SESSION to USER2, which is the ADMIN OPTION demonstration.

Object privileges from USER1 to USER2 (file 07):

| Object | Privilege |
|---|---|
| CARS | SELECT WITH GRANT OPTION, UPDATE (part j) |
| CUSTOMERS | SELECT |
| RENTALS | SELECT, INSERT, UPDATE (parts i and j) |
| CREATE_RENTAL | EXECUTE |
| SEQ_RENTAL | SELECT |
| both views | SELECT |

In file 08 USER2 re-grants SELECT on USER1.CARS to MANAGER_USER, which is the GRANT
OPTION demonstration.

Nothing is granted on RENTALS_LOG. The trigger is owned by USER1 and runs with its
owner's rights, so USER2 does not need any privilege on it.

Verified in DBA_SYS_PRIVS, DBA_ROLE_PRIVS, DBA_TAB_PRIVS, USER_SYS_PRIVS,
USER_TAB_PRIVS_MADE, USER_TAB_PRIVS_RECD and ALL_TAB_PRIVS.

## Data

| CarID | Model | Category | DailyRate |
|---|---|---|---|
| 1 | Toyota Corolla | ECONOMY | 300 |
| 2 | Hyundai Elantra | SEDAN | 400 |
| 3 | Kia Sportage | SUV | 600 |
| 4 | Jeep Wrangler | SUV | 850 |
| 5 | Mercedes C200 | LUXURY | 1500 |
| 6 | Nissan Sunny | ECONOMY | 250 |

Six customers. USER2 loads six rentals in file 08:

| RentalID | Car | Customer | Rental to Return | Days | Cost | Status |
|---|---|---|---|---|---|---|
| 1 | 1 | 1 | 01-NOV to 05-NOV | 4 | 1200 | RETURNED |
| 2 | 2 | 2 | 03-NOV to 06-NOV | 3 | 1200 | RETURNED |
| 3 | 3 | 3 | 10-NOV to 15-NOV | 5 | 3000 | ACTIVE |
| 4 | 5 | 4 | 12-NOV to 14-NOV | 2 | 3000 | CANCELLED |
| 5 | 4 | 5 | 20-NOV to 25-NOV | 5 | 4250 | ACTIVE |
| 6 | 1 | 6 | 01-DEC to 03-DEC | 2 | 600 | RETURNED |

The data is chosen so that car 1 is the most rented car, car 6 is free for a successful
procedure call, car 3 is busy in November for the overlap error, and car 5's only
rental is cancelled, which shows that a cancelled rental does not block a car.

## Expected results

File 10, the functions, before the procedure tests run:

```
FN_AVG_RENTAL_COST('SUV')      = 3625     (3000 + 4250) / 2
FN_AVG_RENTAL_COST('ECONOMY')  =  900     (1200 + 600) / 2
FN_AVG_RENTAL_COST('LUXURY')   =    0     its only rental is cancelled
FN_AVG_RENTAL_COST('TRUCK')    =    0     no such category
FN_TOTAL_CUSTOMER_COST(1)      = 1200
FN_TOTAL_CUSTOMER_COST(3)      = 3000
FN_TOTAL_CUSTOMER_COST(4)      =    0     cancelled rental ignored
FN_TOTAL_CUSTOMER_COST(99)     =    0     customer does not exist
FN_MOST_RENTED_CAR             = Toyota Corolla
```

File 11, the procedure:

| Call | Result |
|---|---|
| car 6, 20-DEC to 24-DEC | inserted, 4 x 250 = 1000, Status ACTIVE |
| car 5, 12-NOV to 14-NOV | inserted, the cancelled rental does not block |
| car 6, 20-DEC to 20-DEC | ORA-20003, return date not later than rental date |
| car 3, 12-NOV to 14-NOV | ORA-20001, car already rented in that period |
| car 999 or customer 999 | ORA-20002, does not exist |

File 15 shows USER2 waiting on USER1 with EVENT `enq: TX - row lock contention` and
BLOCKING_SESSION set to USER1's SID. File 16 ends in ORA-00060 in one of the two
sessions; after both roll back, neither row has changed.

LogID values in RENTALS_LOG can show gaps. A sequence is never rolled back, so the
deadlock demo consumes two numbers. That is normal, not a fault in the trigger.

## Grading map

| Criterion | Files |
|---|---|
| A - users, roles, privileges | 00, 01, 02, 07, 08 |
| B - tables, constraints, data | 02 |
| C - ALTER USER and session info | 09 |
| D - functions | 03, 10 |
| E - stored procedure | 04, 11 |
| F - report block | 12 |
| G - additional query | 13 |
| H - views | 05, 14 |
| I - blocking | 15 |
| J - deadlock | 16 |
| K - trigger and log | 06, 17, 18 |
