# Project 11 - Car Rental System: all SQL scripts

Every script of the project, in run order, with line numbers on the left
of each line so they can be referred to one by one.


## 00_dba_setup.sql

```sql
  1 | -- PROJECT 11 : CAR RENTAL SYSTEM
  2 | -- File 00 - DBA setup (part a)
  3 | -- Run as SYS / SYSTEM  (connected to the PDB, not CDB$ROOT)
  4 | --           sqlplus sys/<pwd>@localhost:1521/FREEPDB1 as sysdba
  5 | -- If you must work in CDB$ROOT, prefix every user / role name
  6 | -- with C##  (C##MANAGER_USER, C##MANAGER_ROLE, C##USER1, ...).
  7 | 
  8 | SET SERVEROUTPUT ON
  9 | SET LINESIZE 200
 10 | SET PAGESIZE 100
 11 | 
 12 | -- Make sure we are in the PDB and not in the root container
 13 | SHOW CON_NAME
 14 | 
 15 | -- ---- clean-up (the 4 DROPs fail with ORA-01918 / ORA-01919
 16 | --      on a fresh database; ignore those errors)
 17 | DROP USER USER2 CASCADE;
 18 | DROP USER USER1 CASCADE;
 19 | DROP USER MANAGER_USER CASCADE;
 20 | DROP ROLE MANAGER_ROLE;
 21 | 
 22 | -- 1. the custom role
 23 | CREATE ROLE MANAGER_ROLE;
 24 | 
 25 | GRANT CREATE SESSION      TO MANAGER_ROLE;
 26 | GRANT CREATE USER         TO MANAGER_ROLE;
 27 | GRANT ALTER USER          TO MANAGER_ROLE;
 28 | GRANT GRANT ANY PRIVILEGE TO MANAGER_ROLE;
 29 | GRANT SELECT ON SYS.V_$SESSION TO MANAGER_ROLE;
 30 | 
 31 | -- 2. the Manager account
 32 | CREATE USER MANAGER_USER IDENTIFIED BY Manager#123
 33 |   DEFAULT TABLESPACE USERS
 34 |   TEMPORARY TABLESPACE TEMP;
 35 | 
 36 | ALTER USER MANAGER_USER QUOTA UNLIMITED ON USERS;
 37 | 
 38 | -- the Manager gets everything THROUGH THE ROLE (plain SQL only)
 39 | GRANT MANAGER_ROLE TO MANAGER_USER;
 40 | 
 41 | -- Addition to the schema of General Rules Section 2, explained:
 42 | -- the Manager is asked to VERIFY the privileges in the data
 43 | -- dictionary, and DBA_* views are not visible to a normal user.
 44 | -- SELECT_CATALOG_ROLE is a built-in role; role privileges are
 45 | -- enough because the Manager only runs plain SQL.
 46 | GRANT SELECT_CATALOG_ROLE TO MANAGER_USER;
 47 | 
 48 | -- data dictionary proof (part a)
 49 | COLUMN GRANTEE   FORMAT A18
 50 | COLUMN PRIVILEGE FORMAT A28
 51 | COLUMN OWNER     FORMAT A12
 52 | COLUMN TABLE_NAME FORMAT A14
 53 | 
 54 | PROMPT System privileges of MANAGER_ROLE (DBA_SYS_PRIVS)
 55 | SELECT GRANTEE, PRIVILEGE, ADMIN_OPTION
 56 | FROM   DBA_SYS_PRIVS
 57 | WHERE  GRANTEE = 'MANAGER_ROLE'
 58 | ORDER  BY PRIVILEGE;
 59 | 
 60 | PROMPT Role granted to the Manager (DBA_ROLE_PRIVS)
 61 | SELECT GRANTEE, GRANTED_ROLE, ADMIN_OPTION, DEFAULT_ROLE
 62 | FROM   DBA_ROLE_PRIVS
 63 | WHERE  GRANTEE = 'MANAGER_USER';
 64 | 
 65 | PROMPT Object privilege held by the role (DBA_TAB_PRIVS)
 66 | SELECT GRANTEE, OWNER, TABLE_NAME, PRIVILEGE
 67 | FROM   DBA_TAB_PRIVS
 68 | WHERE  GRANTEE = 'MANAGER_ROLE';
```


## 01_manager_setup.sql

```sql
  1 | -- File 01 - Manager creates USER1 and USER2 (part a)
  2 | -- Run as MANAGER_USER
  3 | --           CONNECT MANAGER_USER/Manager#123@localhost:1521/FREEPDB1
  4 | 
  5 | SET SERVEROUTPUT ON
  6 | SET LINESIZE 200
  7 | SET PAGESIZE 100
  8 | 
  9 | -- 1. the two project accounts
 10 | CREATE USER USER1 IDENTIFIED BY User1#123
 11 |   DEFAULT TABLESPACE USERS
 12 |   TEMPORARY TABLESPACE TEMP;
 13 | 
 14 | CREATE USER USER2 IDENTIFIED BY User2#123
 15 |   DEFAULT TABLESPACE USERS
 16 |   TEMPORARY TABLESPACE TEMP;
 17 | 
 18 | -- 2. direct system privileges for USER1 (object owner)
 19 | -- Direct grants, not through a role: PL/SQL objects (functions,
 20 | -- procedure, trigger, views) need direct privileges.
 21 | GRANT CREATE SESSION TO USER1 WITH ADMIN OPTION;
 22 | GRANT CREATE TABLE     TO USER1;
 23 | GRANT CREATE SEQUENCE  TO USER1;
 24 | GRANT CREATE VIEW      TO USER1;
 25 | GRANT CREATE PROCEDURE TO USER1;
 26 | GRANT CREATE TRIGGER   TO USER1;
 27 | 
 28 | -- 3. quota so USER1 can actually store segments
 29 | ALTER USER USER1 QUOTA UNLIMITED ON USERS;
 30 | 
 31 | -- USER2 only types DML, it owns nothing -> no quota needed.
 32 | 
 33 | -- data dictionary proof
 34 | COLUMN GRANTEE   FORMAT A10
 35 | COLUMN PRIVILEGE FORMAT A28
 36 | 
 37 | PROMPT System privileges granted to USER1 / USER2
 38 | SELECT GRANTEE, PRIVILEGE, ADMIN_OPTION
 39 | FROM   DBA_SYS_PRIVS
 40 | WHERE  GRANTEE IN ('USER1','USER2')
 41 | ORDER  BY GRANTEE, PRIVILEGE;
```


## 02_user1_objects.sql

```sql
  1 | -- File 02 - Schema and reference data (part b)
  2 | -- Run as USER1
  3 | --           CONNECT USER1/User1#123@localhost:1521/FREEPDB1
  4 | -- Design notes implemented here:
  5 | --   * ReturnDate NOT NULL, CHECK (ReturnDate > RentalDate)
  6 | --   * Cost = rental days * DailyRate, days = CEIL(ReturnDate - RentalDate)
  7 | --   * Status IN ('ACTIVE','RETURNED','CANCELLED')
  8 | --   * money columns NUMBER(10,2), Phone VARCHAR2, *Date columns DATE
  9 | 
 10 | SET SERVEROUTPUT ON
 11 | SET LINESIZE 200
 12 | SET PAGESIZE 100
 13 | 
 14 | -- 0. USER1 passes CREATE SESSION on to USER2
 15 | --      (possible only because it was granted WITH ADMIN OPTION)
 16 | GRANT CREATE SESSION TO USER2;
 17 | 
 18 | -- 1. clean-up (ignore errors on a fresh schema)
 19 | DROP TRIGGER TRG_RENTALS_LOG;
 20 | DROP VIEW V_RENTALS_DETAILS;
 21 | DROP VIEW V_RENTALS_SUMMARY;
 22 | DROP PROCEDURE CREATE_RENTAL;
 23 | DROP FUNCTION FN_AVG_RENTAL_COST;
 24 | DROP FUNCTION FN_TOTAL_CUSTOMER_COST;
 25 | DROP FUNCTION FN_MOST_RENTED_CAR;
 26 | DROP TABLE RENTALS_LOG CASCADE CONSTRAINTS;
 27 | DROP TABLE RENTALS     CASCADE CONSTRAINTS;
 28 | DROP TABLE CARS        CASCADE CONSTRAINTS;
 29 | DROP TABLE CUSTOMERS   CASCADE CONSTRAINTS;
 30 | DROP SEQUENCE SEQ_CAR;
 31 | DROP SEQUENCE SEQ_CUSTOMER;
 32 | DROP SEQUENCE SEQ_RENTAL;
 33 | DROP SEQUENCE SEQ_RENTALS_LOG;
 34 | 
 35 | -- 2. reference table : CARS
 36 | CREATE TABLE CARS (
 37 |   CarID     NUMBER(6)      CONSTRAINT PK_CARS PRIMARY KEY,
 38 |   Model     VARCHAR2(50)   CONSTRAINT NN_CARS_MODEL    NOT NULL,
 39 |   Category  VARCHAR2(20)   CONSTRAINT NN_CARS_CATEGORY NOT NULL,
 40 |   DailyRate NUMBER(10,2)   CONSTRAINT NN_CARS_RATE     NOT NULL,
 41 |   CONSTRAINT CK_CARS_RATE CHECK (DailyRate > 0)
 42 | );
 43 | 
 44 | -- 3. reference table : CUSTOMERS
 45 | CREATE TABLE CUSTOMERS (
 46 |   CustomerID NUMBER(6)     CONSTRAINT PK_CUSTOMERS PRIMARY KEY,
 47 |   Name       VARCHAR2(60)  CONSTRAINT NN_CUST_NAME  NOT NULL,
 48 |   Phone      VARCHAR2(20)  CONSTRAINT NN_CUST_PHONE NOT NULL,
 49 |   CONSTRAINT UQ_CUST_PHONE UNIQUE (Phone)
 50 | );
 51 | 
 52 | -- 4. transaction table : RENTALS
 53 | CREATE TABLE RENTALS (
 54 |   RentalID   NUMBER(8)     CONSTRAINT PK_RENTALS PRIMARY KEY,
 55 |   CarID      NUMBER(6)     CONSTRAINT NN_RENT_CAR  NOT NULL,
 56 |   CustomerID NUMBER(6)     CONSTRAINT NN_RENT_CUST NOT NULL,
 57 |   RentalDate DATE          CONSTRAINT NN_RENT_RDATE NOT NULL,
 58 |   ReturnDate DATE          CONSTRAINT NN_RENT_XDATE NOT NULL,
 59 |   Cost       NUMBER(10,2)  CONSTRAINT NN_RENT_COST  NOT NULL,
 60 |   Status     VARCHAR2(10)  DEFAULT 'ACTIVE' CONSTRAINT NN_RENT_STATUS NOT NULL,
 61 |   CONSTRAINT FK_RENT_CAR  FOREIGN KEY (CarID)      REFERENCES CARS(CarID),
 62 |   CONSTRAINT FK_RENT_CUST FOREIGN KEY (CustomerID) REFERENCES CUSTOMERS(CustomerID),
 63 |   CONSTRAINT CK_RENT_DATES  CHECK (ReturnDate > RentalDate),
 64 |   CONSTRAINT CK_RENT_COST   CHECK (Cost > 0),
 65 |   CONSTRAINT CK_RENT_STATUS CHECK (Status IN ('ACTIVE','RETURNED','CANCELLED'))
 66 | );
 67 | 
 68 | -- 5. log table (part k)
 69 | CREATE TABLE RENTALS_LOG (
 70 |   LogID      NUMBER(10)   CONSTRAINT PK_RENTALS_LOG PRIMARY KEY,
 71 |   RentalID   NUMBER(8)    CONSTRAINT NN_LOG_RENTAL NOT NULL,
 72 |   ActionType VARCHAR2(10) CONSTRAINT NN_LOG_ACTION NOT NULL,
 73 |   ActionTime TIMESTAMP    DEFAULT SYSTIMESTAMP     NOT NULL,
 74 |   CONSTRAINT CK_LOG_ACTION CHECK (ActionType IN ('INSERT','UPDATE'))
 75 | );
 76 | 
 77 | -- 6. sequences
 78 | CREATE SEQUENCE SEQ_CAR         START WITH 1 INCREMENT BY 1 NOCACHE;
 79 | CREATE SEQUENCE SEQ_CUSTOMER    START WITH 1 INCREMENT BY 1 NOCACHE;
 80 | CREATE SEQUENCE SEQ_RENTAL      START WITH 1 INCREMENT BY 1 NOCACHE;
 81 | CREATE SEQUENCE SEQ_RENTALS_LOG START WITH 1 INCREMENT BY 1 NOCACHE;
 82 | 
 83 | -- 7. reference data : CARS (6 rows, 4 categories)
 84 | INSERT INTO CARS VALUES (SEQ_CAR.NEXTVAL, 'Toyota Corolla',  'ECONOMY',  300.00);
 85 | INSERT INTO CARS VALUES (SEQ_CAR.NEXTVAL, 'Hyundai Elantra', 'SEDAN',    400.00);
 86 | INSERT INTO CARS VALUES (SEQ_CAR.NEXTVAL, 'Kia Sportage',    'SUV',      600.00);
 87 | INSERT INTO CARS VALUES (SEQ_CAR.NEXTVAL, 'Jeep Wrangler',   'SUV',      850.00);
 88 | INSERT INTO CARS VALUES (SEQ_CAR.NEXTVAL, 'Mercedes C200',   'LUXURY',  1500.00);
 89 | INSERT INTO CARS VALUES (SEQ_CAR.NEXTVAL, 'Nissan Sunny',    'ECONOMY',  250.00);
 90 | 
 91 | -- 8. reference data : CUSTOMERS (6 rows)
 92 | INSERT INTO CUSTOMERS VALUES (SEQ_CUSTOMER.NEXTVAL, 'Ahmed Hassan',  '01001110001');
 93 | INSERT INTO CUSTOMERS VALUES (SEQ_CUSTOMER.NEXTVAL, 'Mona Saleh',    '01001110002');
 94 | INSERT INTO CUSTOMERS VALUES (SEQ_CUSTOMER.NEXTVAL, 'Karim Fouad',   '01001110003');
 95 | INSERT INTO CUSTOMERS VALUES (SEQ_CUSTOMER.NEXTVAL, 'Sara Adel',     '01001110004');
 96 | INSERT INTO CUSTOMERS VALUES (SEQ_CUSTOMER.NEXTVAL, 'Omar Khaled',   '01001110005');
 97 | INSERT INTO CUSTOMERS VALUES (SEQ_CUSTOMER.NEXTVAL, 'Nourhan Tarek', '01001110006');
 98 | 
 99 | COMMIT;
100 | 
101 | -- 9. check
102 | COLUMN MODEL FORMAT A18
103 | COLUMN NAME  FORMAT A18
104 | SELECT * FROM CARS      ORDER BY CarID;
105 | SELECT * FROM CUSTOMERS ORDER BY CustomerID;
106 | 
107 | PROMPT Constraints created on the project tables
108 | COLUMN TABLE_NAME      FORMAT A12
109 | COLUMN CONSTRAINT_NAME FORMAT A20
110 | COLUMN SEARCH_CONDITION FORMAT A45
111 | SELECT TABLE_NAME, CONSTRAINT_NAME, CONSTRAINT_TYPE, SEARCH_CONDITION
112 | FROM   USER_CONSTRAINTS
113 | WHERE  TABLE_NAME IN ('CARS','CUSTOMERS','RENTALS','RENTALS_LOG')
114 | ORDER  BY TABLE_NAME, CONSTRAINT_TYPE;
```


## 03_user1_functions.sql

```sql
  1 | -- File 03 - The three functions (part d)
  2 | -- Run as USER1
  3 | -- Rules applied: averages / totals return NUMBER and return 0
  4 | -- when no row matches (NVL); CANCELLED rentals are ignored.
  5 | 
  6 | SET SERVEROUTPUT ON
  7 | SET LINESIZE 200
  8 | 
  9 | -- d.1  Average Rental Cost for a given Car Category
 10 | CREATE OR REPLACE FUNCTION FN_AVG_RENTAL_COST (p_category IN VARCHAR2)
 11 | RETURN NUMBER
 12 | IS
 13 |   v_avg NUMBER;
 14 | BEGIN
 15 |   SELECT NVL(AVG(r.Cost), 0)
 16 |   INTO   v_avg
 17 |   FROM   RENTALS r
 18 |          JOIN CARS c ON c.CarID = r.CarID
 19 |   WHERE  UPPER(c.Category) = UPPER(TRIM(p_category))
 20 |   AND    r.Status <> 'CANCELLED';
 21 | 
 22 |   RETURN ROUND(v_avg, 2);
 23 | END FN_AVG_RENTAL_COST;
 24 | /
 25 | 
 26 | -- d.2  Total rental cost for a given Customer
 27 | CREATE OR REPLACE FUNCTION FN_TOTAL_CUSTOMER_COST (p_customer_id IN NUMBER)
 28 | RETURN NUMBER
 29 | IS
 30 |   v_total NUMBER;
 31 | BEGIN
 32 |   SELECT NVL(SUM(r.Cost), 0)
 33 |   INTO   v_total
 34 |   FROM   RENTALS r
 35 |   WHERE  r.CustomerID = p_customer_id
 36 |   AND    r.Status <> 'CANCELLED';
 37 | 
 38 |   RETURN ROUND(v_total, 2);
 39 | END FN_TOTAL_CUSTOMER_COST;
 40 | /
 41 | 
 42 | -- d.3  Most rented Car : returns its Model
 43 | --          ties are broken by the smallest CarID
 44 | CREATE OR REPLACE FUNCTION FN_MOST_RENTED_CAR
 45 | RETURN VARCHAR2
 46 | IS
 47 |   v_model CARS.Model%TYPE;
 48 | BEGIN
 49 |   SELECT Model
 50 |   INTO   v_model
 51 |   FROM ( SELECT c.CarID, c.Model, COUNT(*) AS Rentals_Count
 52 |          FROM   CARS c
 53 |                 JOIN RENTALS r ON r.CarID = c.CarID
 54 |          WHERE  r.Status <> 'CANCELLED'
 55 |          GROUP  BY c.CarID, c.Model
 56 |          ORDER  BY COUNT(*) DESC, c.CarID ASC )
 57 |   WHERE ROWNUM = 1;
 58 | 
 59 |   RETURN v_model;
 60 | EXCEPTION
 61 |   WHEN NO_DATA_FOUND THEN
 62 |     RETURN NULL;          -- no rental in the table at all
 63 | END FN_MOST_RENTED_CAR;
 64 | /
 65 | 
 66 | SHOW ERRORS
 67 | 
 68 | PROMPT Compiled objects
 69 | COLUMN OBJECT_NAME FORMAT A28
 70 | SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
 71 | FROM   USER_OBJECTS
 72 | WHERE  OBJECT_TYPE = 'FUNCTION'
 73 | ORDER  BY OBJECT_NAME;
```


## 04_user1_procedure.sql

```sql
  1 | -- File 04 - Stored procedure CREATE_RENTAL (part e)
  2 | -- Run as USER1
  3 | -- Rules:
  4 | --   -20003  p_return_date <= p_rental_date
  5 | --   -20001  a non-cancelled rental of the same car overlaps
  6 | --           the requested dates
  7 | --   -20002  car or customer does not exist (extra validation,
  8 | --           added so that every condition is checked)
  9 | --   success -> INSERT with Status 'ACTIVE' and
 10 | --              Cost = CEIL(ReturnDate - RentalDate) * DailyRate
 11 | --   The procedure does not commit; the calling block does.
 12 | --   Overlap rule: existing.RentalDate < new.ReturnDate
 13 | --             AND existing.ReturnDate > new.RentalDate
 14 | 
 15 | SET SERVEROUTPUT ON
 16 | SET LINESIZE 200
 17 | 
 18 | CREATE OR REPLACE PROCEDURE CREATE_RENTAL (
 19 |   p_car_id      IN NUMBER,
 20 |   p_customer_id IN NUMBER,
 21 |   p_rental_date IN DATE,
 22 |   p_return_date IN DATE
 23 | )
 24 | IS
 25 |   v_rate      CARS.DailyRate%TYPE;
 26 |   v_days      NUMBER;
 27 |   v_cost      NUMBER;
 28 |   v_overlap   NUMBER;
 29 |   v_cust      NUMBER;
 30 |   v_rental_id RENTALS.RentalID%TYPE;
 31 | BEGIN
 32 |   -- 1) date order
 33 |   IF p_return_date <= p_rental_date THEN
 34 |     RAISE_APPLICATION_ERROR(-20003,
 35 |       'Return date must be later than the rental date.');
 36 |   END IF;
 37 | 
 38 |   -- 2) the car must exist (we also need its DailyRate)
 39 |   BEGIN
 40 |     SELECT DailyRate INTO v_rate
 41 |     FROM   CARS
 42 |     WHERE  CarID = p_car_id;
 43 |   EXCEPTION
 44 |     WHEN NO_DATA_FOUND THEN
 45 |       RAISE_APPLICATION_ERROR(-20002,
 46 |         'Car ' || p_car_id || ' does not exist.');
 47 |   END;
 48 | 
 49 |   -- 3) the customer must exist
 50 |   SELECT COUNT(*) INTO v_cust
 51 |   FROM   CUSTOMERS
 52 |   WHERE  CustomerID = p_customer_id;
 53 | 
 54 |   IF v_cust = 0 THEN
 55 |     RAISE_APPLICATION_ERROR(-20002,
 56 |       'Customer ' || p_customer_id || ' does not exist.');
 57 |   END IF;
 58 | 
 59 |   -- 4) the car must be free for the whole period
 60 |   --    CANCELLED rentals never block a car.
 61 |   SELECT COUNT(*) INTO v_overlap
 62 |   FROM   RENTALS
 63 |   WHERE  CarID = p_car_id
 64 |   AND    Status <> 'CANCELLED'
 65 |   AND    RentalDate < p_return_date
 66 |   AND    ReturnDate > p_rental_date;
 67 | 
 68 |   IF v_overlap > 0 THEN
 69 |     RAISE_APPLICATION_ERROR(-20001,
 70 |       'Car ' || p_car_id || ' is already rented during the requested period.');
 71 |   END IF;
 72 | 
 73 |   -- 5) everything is valid -> insert
 74 |   v_days := CEIL(p_return_date - p_rental_date);   -- partial day = one day
 75 |   v_cost := v_days * v_rate;
 76 |   v_rental_id := SEQ_RENTAL.NEXTVAL;
 77 | 
 78 |   INSERT INTO RENTALS (RentalID, CarID, CustomerID,
 79 |                        RentalDate, ReturnDate, Cost, Status)
 80 |   VALUES (v_rental_id, p_car_id, p_customer_id,
 81 |           p_rental_date, p_return_date, v_cost, 'ACTIVE');
 82 | 
 83 |   DBMS_OUTPUT.PUT_LINE('Rental ' || v_rental_id || ' created: '
 84 |     || v_days || ' day(s) x ' || v_rate || ' = ' || v_cost);
 85 | END CREATE_RENTAL;
 86 | /
 87 | 
 88 | SHOW ERRORS
 89 | 
 90 | SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
 91 | FROM   USER_OBJECTS
 92 | WHERE  OBJECT_NAME = 'CREATE_RENTAL';
```


## 05_user1_views.sql

```sql
  1 | -- File 05 - The two views (part h)
  2 | -- Run as USER1
  3 | SET LINESIZE 200
  4 | SET PAGESIZE 100
  5 | 
  6 | -- h.1  V_RENTALS_DETAILS
  7 | -- Rentals with Customer Name, Car Model, Category and number of days
  8 | CREATE OR REPLACE VIEW V_RENTALS_DETAILS AS
  9 | SELECT r.RentalID,
 10 |        cu.Name          AS Customer_Name,
 11 |        ca.Model         AS Car_Model,
 12 |        ca.Category      AS Car_Category,
 13 |        r.RentalDate,
 14 |        r.ReturnDate,
 15 |        CEIL(r.ReturnDate - r.RentalDate) AS Rental_Days,
 16 |        r.Cost,
 17 |        r.Status
 18 | FROM   RENTALS   r
 19 |        JOIN CARS      ca ON ca.CarID      = r.CarID
 20 |        JOIN CUSTOMERS cu ON cu.CustomerID = r.CustomerID;
 21 | 
 22 | -- h.2  V_RENTALS_SUMMARY
 23 | -- number of rentals and total Cost per Car Category
 24 | CREATE OR REPLACE VIEW V_RENTALS_SUMMARY AS
 25 | SELECT ca.Category          AS Car_Category,
 26 |        COUNT(r.RentalID)    AS Rentals_Count,
 27 |        NVL(SUM(r.Cost), 0)  AS Total_Cost
 28 | FROM   CARS ca
 29 |        LEFT JOIN RENTALS r ON r.CarID = ca.CarID
 30 |                           AND r.Status <> 'CANCELLED'
 31 | GROUP  BY ca.Category;
 32 | 
 33 | COLUMN VIEW_NAME FORMAT A22
 34 | SELECT VIEW_NAME FROM USER_VIEWS ORDER BY VIEW_NAME;
 35 | 
 36 | -- SELECT * on both views is shown in file 14, after USER2 has
 37 | -- loaded the transaction table.
```


## 06_user1_trigger.sql

```sql
  1 | -- File 06 - Trigger on RENTALS (part k)
  2 | -- Run as USER1
  3 | -- AFTER INSERT OR UPDATE ... FOR EACH ROW, with the INSERTING /
  4 | -- UPDATING predicates. The trigger runs with its owner's rights,
  5 | -- so USER2 needs no privilege at all on RENTALS_LOG.
  6 | -- Created BEFORE the demonstrations (file 17).
  7 | 
  8 | SET SERVEROUTPUT ON
  9 | 
 10 | CREATE OR REPLACE TRIGGER TRG_RENTALS_LOG
 11 | AFTER INSERT OR UPDATE ON RENTALS
 12 | FOR EACH ROW
 13 | DECLARE
 14 |   v_action RENTALS_LOG.ActionType%TYPE;
 15 | BEGIN
 16 |   IF INSERTING THEN
 17 |     v_action := 'INSERT';
 18 |   ELSIF UPDATING THEN
 19 |     v_action := 'UPDATE';
 20 |   END IF;
 21 | 
 22 |   INSERT INTO RENTALS_LOG (LogID, RentalID, ActionType, ActionTime)
 23 |   VALUES (SEQ_RENTALS_LOG.NEXTVAL,
 24 |           NVL(:NEW.RentalID, :OLD.RentalID),
 25 |           v_action,
 26 |           SYSTIMESTAMP);
 27 | END TRG_RENTALS_LOG;
 28 | /
 29 | 
 30 | SHOW ERRORS
 31 | 
 32 | COLUMN TRIGGER_NAME FORMAT A20
 33 | SELECT TRIGGER_NAME, TRIGGER_TYPE, TRIGGERING_EVENT, STATUS
 34 | FROM   USER_TRIGGERS
 35 | WHERE  TABLE_NAME = 'RENTALS';
```


## 07_user1_grants.sql

```sql
  1 | -- File 07 - Object privileges USER1 to USER2 (part a)
  2 | -- Run as USER1
  3 | SET LINESIZE 200
  4 | SET PAGESIZE 100
  5 | 
  6 | -- SELECT on every project table.
  7 | -- SELECT on the reference table CARS is given WITH GRANT OPTION
  8 | -- (at least one object privilege must carry it).
  9 | GRANT SELECT ON CARS      TO USER2 WITH GRANT OPTION;
 10 | GRANT SELECT ON CUSTOMERS TO USER2;
 11 | GRANT SELECT ON RENTALS   TO USER2;
 12 | 
 13 | -- INSERT + UPDATE on the transaction table (data entry, part i)
 14 | GRANT INSERT, UPDATE ON RENTALS TO USER2;
 15 | 
 16 | -- UPDATE on the reference table CARS -> needed for the deadlock (part j)
 17 | GRANT UPDATE ON CARS TO USER2;
 18 | 
 19 | -- EXECUTE on the stored procedure
 20 | GRANT EXECUTE ON CREATE_RENTAL TO USER2;
 21 | 
 22 | -- SELECT on the sequence so USER2 can generate RentalID values
 23 | -- for its own direct INSERTs (addition, explained).
 24 | GRANT SELECT ON SEQ_RENTAL TO USER2;
 25 | 
 26 | -- The views are handy for USER2 as well (optional)
 27 | GRANT SELECT ON V_RENTALS_DETAILS TO USER2;
 28 | GRANT SELECT ON V_RENTALS_SUMMARY TO USER2;
 29 | 
 30 | -- Note: no privilege is granted on RENTALS_LOG. The trigger is
 31 | --       owned by USER1 and runs with its owner's rights.
 32 | 
 33 | -- data dictionary proof
 34 | COLUMN GRANTEE   FORMAT A10
 35 | COLUMN TABLE_NAME FORMAT A20
 36 | COLUMN PRIVILEGE FORMAT A12
 37 | COLUMN GRANTOR   FORMAT A10
 38 | 
 39 | PROMPT Privileges USER1 has GRANTED (USER_TAB_PRIVS_MADE)
 40 | SELECT GRANTEE, TABLE_NAME, PRIVILEGE, GRANTABLE
 41 | FROM   USER_TAB_PRIVS_MADE
 42 | ORDER  BY TABLE_NAME, PRIVILEGE;
 43 | 
 44 | PROMPT System privileges of USER1 (USER_SYS_PRIVS)
 45 | SELECT PRIVILEGE, ADMIN_OPTION FROM USER_SYS_PRIVS ORDER BY PRIVILEGE;
```


## 08_user2_inserts.sql

```sql
  1 | -- File 08 - USER2 loads the transaction table (part a)
  2 | -- Run as USER2
  3 | --           CONNECT USER2/User2#123@localhost:1521/FREEPDB1
  4 | -- 6 valid rows. Every row satisfies ReturnDate > RentalDate,
  5 | -- Cost = CEIL(ReturnDate - RentalDate) * DailyRate and points to
  6 | -- existing CARS / CUSTOMERS rows.
  7 | -- Direct INSERTs do NOT have to keep any counter in step; only
  8 | -- the stored procedure computes Cost by itself.
  9 | 
 10 | SET LINESIZE 200
 11 | SET PAGESIZE 100
 12 | 
 13 | -- Car 1 Toyota Corolla  300/day   4 days -> 1200
 14 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 15 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 1, 1, DATE '2026-11-01', DATE '2026-11-05', 1200.00, 'RETURNED');
 16 | 
 17 | -- Car 2 Hyundai Elantra 400/day   3 days -> 1200
 18 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 19 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 2, 2, DATE '2026-11-03', DATE '2026-11-06', 1200.00, 'RETURNED');
 20 | 
 21 | -- Car 3 Kia Sportage    600/day   5 days -> 3000   (still ACTIVE)
 22 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 23 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 3, 3, DATE '2026-11-10', DATE '2026-11-15', 3000.00, 'ACTIVE');
 24 | 
 25 | -- Car 5 Mercedes C200  1500/day   2 days -> 3000   (CANCELLED: must not block the car)
 26 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 27 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 5, 4, DATE '2026-11-12', DATE '2026-11-14', 3000.00, 'CANCELLED');
 28 | 
 29 | -- Car 4 Jeep Wrangler   850/day   5 days -> 4250   (still ACTIVE)
 30 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 31 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 4, 5, DATE '2026-11-20', DATE '2026-11-25', 4250.00, 'ACTIVE');
 32 | 
 33 | -- Car 1 again           300/day   2 days ->  600   (makes car 1 the most rented one)
 34 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 35 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 1, 6, DATE '2026-12-01', DATE '2026-12-03', 600.00, 'RETURNED');
 36 | 
 37 | COMMIT;
 38 | 
 39 | COLUMN STATUS FORMAT A10
 40 | SELECT RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status
 41 | FROM   USER1.RENTALS
 42 | ORDER  BY RentalID;
 43 | 
 44 | -- privileges USER2 received
 45 | COLUMN OWNER FORMAT A10
 46 | COLUMN TABLE_NAME FORMAT A20
 47 | COLUMN PRIVILEGE FORMAT A12
 48 | COLUMN GRANTOR FORMAT A10
 49 | 
 50 | PROMPT USER_TAB_PRIVS_RECD (what USER2 received)
 51 | SELECT OWNER, TABLE_NAME, GRANTOR, PRIVILEGE, GRANTABLE
 52 | FROM   USER_TAB_PRIVS_RECD
 53 | ORDER  BY TABLE_NAME, PRIVILEGE;
 54 | 
 55 | PROMPT GRANT OPTION demo: USER2 passes SELECT on CARS on
 56 | -- works only because SELECT on CARS was granted WITH GRANT OPTION
 57 | GRANT SELECT ON USER1.CARS TO MANAGER_USER;
 58 | 
 59 | PROMPT The re-granted privilege (grants whose GRANTOR is USER2)
 60 | -- Note: ALL_TAB_PRIVS names the owner column TABLE_SCHEMA (DBA_TAB_PRIVS uses OWNER)
 61 | COLUMN GRANTEE      FORMAT A14
 62 | COLUMN TABLE_SCHEMA FORMAT A12
 63 | COLUMN TABLE_NAME   FORMAT A14
 64 | SELECT GRANTEE, TABLE_SCHEMA, TABLE_NAME, PRIVILEGE, GRANTABLE
 65 | FROM   ALL_TAB_PRIVS
 66 | WHERE  GRANTOR = USER;
```


## 09_manager_alter_user.sql

```sql
  1 | -- File 09 - ALTER USER and session info (part c)
  2 | -- Run as MANAGER_USER   (same session for both steps)
  3 | --           CONNECT MANAGER_USER/Manager#123@localhost:1521/FREEPDB1
  4 | 
  5 | SET LINESIZE 200
  6 | SET PAGESIZE 100
  7 | 
  8 | -- 1. the Manager modifies USER2
  9 | -- (a) change the password
 10 | ALTER USER USER2 IDENTIFIED BY User2#456;
 11 | 
 12 | -- (b) lock, then UNLOCK again - USER2 must not stay locked
 13 | ALTER USER USER2 ACCOUNT LOCK;
 14 | ALTER USER USER2 ACCOUNT UNLOCK;
 15 | 
 16 | -- (c) change the quota
 17 | ALTER USER USER2 QUOTA 10M ON USERS;
 18 | 
 19 | PROMPT USER2 after the change (DBA_USERS)
 20 | COLUMN USERNAME FORMAT A12
 21 | COLUMN ACCOUNT_STATUS FORMAT A16
 22 | COLUMN DEFAULT_TABLESPACE FORMAT A16
 23 | SELECT USERNAME, ACCOUNT_STATUS, DEFAULT_TABLESPACE
 24 | FROM   DBA_USERS
 25 | WHERE  USERNAME = 'USER2';
 26 | 
 27 | PROMPT Quota of USER2 (DBA_TS_QUOTAS)
 28 | SELECT USERNAME, TABLESPACE_NAME, MAX_BYTES
 29 | FROM   DBA_TS_QUOTAS
 30 | WHERE  USERNAME = 'USER2';
 31 | 
 32 | -- 2. current session: username, SID, SERIAL#
 33 | PROMPT Current session (V$SESSION filtered by SYS_CONTEXT)
 34 | COLUMN USERNAME FORMAT A14
 35 | COLUMN PROGRAM  FORMAT A24
 36 | SELECT USERNAME, SID, SERIAL#, PROGRAM
 37 | FROM   V$SESSION
 38 | WHERE  SID = SYS_CONTEXT('USERENV','SID');
 39 | 
 40 | -- Note: the new password of USER2 is User2#456 from now on.
```


## 10_test_functions.sql

```sql
  1 | -- File 10 - Testing the three functions (part d)
  2 | -- Run as USER1
  3 | SET LINESIZE 200
  4 | SET PAGESIZE 100
  5 | SET SERVEROUTPUT ON
  6 | 
  7 | -- d.1  Average Rental Cost per Car Category
  8 | PROMPT FN_AVG_RENTAL_COST
  9 | SELECT FN_AVG_RENTAL_COST('SUV')     AS AVG_SUV,
 10 |        FN_AVG_RENTAL_COST('ECONOMY') AS AVG_ECONOMY,
 11 |        FN_AVG_RENTAL_COST('LUXURY')  AS AVG_LUXURY,   -- 0: only rental is CANCELLED
 12 |        FN_AVG_RENTAL_COST('TRUCK')   AS AVG_UNKNOWN   -- 0: no such category
 13 | FROM   DUAL;
 14 | 
 15 | -- d.2  Total rental cost per Customer
 16 | PROMPT FN_TOTAL_CUSTOMER_COST
 17 | SELECT FN_TOTAL_CUSTOMER_COST(1) AS CUST_1,
 18 |        FN_TOTAL_CUSTOMER_COST(3) AS CUST_3,
 19 |        FN_TOTAL_CUSTOMER_COST(4) AS CUST_4,   -- 0: his rental is CANCELLED
 20 |        FN_TOTAL_CUSTOMER_COST(99) AS CUST_99  -- 0: customer does not exist
 21 | FROM   DUAL;
 22 | 
 23 | -- same function over every customer
 24 | COLUMN NAME FORMAT A18
 25 | SELECT c.CustomerID, c.Name, FN_TOTAL_CUSTOMER_COST(c.CustomerID) AS TOTAL_SPENT
 26 | FROM   CUSTOMERS c
 27 | ORDER  BY c.CustomerID;
 28 | 
 29 | -- d.3  Most rented Car
 30 | PROMPT FN_MOST_RENTED_CAR
 31 | SELECT FN_MOST_RENTED_CAR AS MOST_RENTED_MODEL FROM DUAL;
```


## 11_test_procedure.sql

```sql
  1 | -- File 11 - Testing CREATE_RENTAL (part e)
  2 | -- Run as USER1   (USER2 may run it too: it has EXECUTE,
  3 | --                    then call USER1.CREATE_RENTAL(...) )
  4 | -- One successful call and one failing call PER RULE.
  5 | -- The procedure never commits; each block below commits or
  6 | -- rolls back itself.
  7 | 
  8 | SET SERVEROUTPUT ON
  9 | SET LINESIZE 200
 10 | 
 11 | PROMPT 1) SUCCESS : free car
 12 | BEGIN
 13 |   -- car 6 (Nissan Sunny, 250/day) has no rental at all
 14 |   CREATE_RENTAL(6, 1, DATE '2026-12-20', DATE '2026-12-24');  -- 4 days -> 1000
 15 |   COMMIT;
 16 |   DBMS_OUTPUT.PUT_LINE('OK - rental inserted and committed.');
 17 | END;
 18 | /
 19 | 
 20 | PROMPT 2) SUCCESS : CANCELLED rental never blocks
 21 | BEGIN
 22 |   -- car 5 has a CANCELLED rental 2026-11-12 .. 2026-11-14,
 23 |   -- so exactly the same period must be accepted
 24 |   CREATE_RENTAL(5, 2, DATE '2026-11-12', DATE '2026-11-14');  -- 2 days -> 3000
 25 |   COMMIT;
 26 |   DBMS_OUTPUT.PUT_LINE('OK - cancelled rental did not block the car.');
 27 | END;
 28 | /
 29 | 
 30 | PROMPT 3) FAIL -20003 : ReturnDate <= RentalDate
 31 | BEGIN
 32 |   CREATE_RENTAL(6, 1, DATE '2026-12-20', DATE '2026-12-20');
 33 |   COMMIT;
 34 | EXCEPTION
 35 |   WHEN OTHERS THEN
 36 |     ROLLBACK;
 37 |     DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
 38 | END;
 39 | /
 40 | 
 41 | PROMPT 4) FAIL -20001 : overlapping rental
 42 | BEGIN
 43 |   -- car 3 is ACTIVE from 2026-11-10 to 2026-11-15
 44 |   CREATE_RENTAL(3, 2, DATE '2026-11-12', DATE '2026-11-14');
 45 |   COMMIT;
 46 | EXCEPTION
 47 |   WHEN OTHERS THEN
 48 |     ROLLBACK;
 49 |     DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
 50 | END;
 51 | /
 52 | 
 53 | PROMPT 5) FAIL -20002 : car / customer missing
 54 | BEGIN
 55 |   CREATE_RENTAL(999, 1, DATE '2026-12-26', DATE '2026-12-28');
 56 |   COMMIT;
 57 | EXCEPTION
 58 |   WHEN OTHERS THEN
 59 |     ROLLBACK;
 60 |     DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
 61 | END;
 62 | /
 63 | 
 64 | BEGIN
 65 |   CREATE_RENTAL(6, 999, DATE '2026-12-26', DATE '2026-12-28');
 66 |   COMMIT;
 67 | EXCEPTION
 68 |   WHEN OTHERS THEN
 69 |     ROLLBACK;
 70 |     DBMS_OUTPUT.PUT_LINE('Expected failure -> ' || SQLERRM);
 71 | END;
 72 | /
 73 | 
 74 | PROMPT RENTALS after the tests
 75 | COLUMN STATUS FORMAT A10
 76 | SELECT RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status
 77 | FROM   RENTALS ORDER BY RentalID;
```


## 12_report_block.sql

```sql
  1 | -- File 12 - Report block (part f)
  2 | -- Run as USER1
  3 | -- Cursor FOR LOOP over one joined query, DBMS_OUTPUT.PUT_LINE
  4 | -- for every record, IF / ELSIF / ELSE for the status label:
  5 | --   ACTIVE -> 'On rent', RETURNED -> 'Returned',
  6 | --   CANCELLED -> 'Cancelled'
  7 | 
  8 | SET SERVEROUTPUT ON SIZE UNLIMITED
  9 | SET LINESIZE 200
 10 | 
 11 | DECLARE
 12 |   v_label   VARCHAR2(20);
 13 |   v_count   PLS_INTEGER := 0;
 14 |   v_revenue NUMBER := 0;
 15 | BEGIN
 16 |   DBMS_OUTPUT.PUT_LINE(RPAD('-', 106, '-'));
 17 |   DBMS_OUTPUT.PUT_LINE(
 18 |        RPAD('CUSTOMER', 18) || RPAD('CAR MODEL', 18) || RPAD('CATEGORY', 10)
 19 |     || RPAD('RENTAL', 12)   || RPAD('RETURN', 12)
 20 |     || LPAD('COST', 12)     || '  ' || 'STATUS');
 21 |   DBMS_OUTPUT.PUT_LINE(RPAD('-', 106, '-'));
 22 | 
 23 |   FOR rec IN (
 24 |       SELECT cu.Name        AS customer_name,
 25 |              ca.Model       AS car_model,
 26 |              ca.Category    AS car_category,
 27 |              r.RentalDate,
 28 |              r.ReturnDate,
 29 |              r.Cost,
 30 |              r.Status
 31 |       FROM   RENTALS   r
 32 |              JOIN CARS      ca ON ca.CarID      = r.CarID
 33 |              JOIN CUSTOMERS cu ON cu.CustomerID = r.CustomerID
 34 |       ORDER  BY r.RentalID )
 35 |   LOOP
 36 |     IF rec.Status = 'ACTIVE' THEN
 37 |       v_label := 'On rent';
 38 |     ELSIF rec.Status = 'RETURNED' THEN
 39 |       v_label := 'Returned';
 40 |     ELSIF rec.Status = 'CANCELLED' THEN
 41 |       v_label := 'Cancelled';
 42 |     ELSE
 43 |       v_label := 'Unknown';
 44 |     END IF;
 45 | 
 46 |     DBMS_OUTPUT.PUT_LINE(
 47 |          RPAD(rec.customer_name, 18)
 48 |       || RPAD(rec.car_model, 18)
 49 |       || RPAD(rec.car_category, 10)
 50 |       || RPAD(TO_CHAR(rec.RentalDate, 'DD-MON-YY'), 12)
 51 |       || RPAD(TO_CHAR(rec.ReturnDate, 'DD-MON-YY'), 12)
 52 |       || LPAD(TO_CHAR(rec.Cost, '99999990.99'), 12)
 53 |       || '  ' || v_label);
 54 | 
 55 |     v_count := v_count + 1;
 56 |     IF rec.Status <> 'CANCELLED' THEN
 57 |       v_revenue := v_revenue + rec.Cost;
 58 |     END IF;
 59 |   END LOOP;
 60 | 
 61 |   DBMS_OUTPUT.PUT_LINE(RPAD('-', 106, '-'));
 62 |   DBMS_OUTPUT.PUT_LINE('Rentals listed : ' || v_count);
 63 |   DBMS_OUTPUT.PUT_LINE('Revenue (cancelled excluded) : ' || TO_CHAR(v_revenue, '99999990.99'));
 64 | END;
 65 | /
```


## 13_extra_query.sql

```sql
  1 | -- File 13 - Additional SQL query (part g)
  2 | -- Run as USER1
  3 | -- Car categories with: number of rentals, total days rented and
  4 | -- total revenue. It joins CARS and RENTALS and is not a copy of
  5 | -- V_RENTALS_DETAILS (that view is row-per-rental, this is an
  6 | -- aggregate per category with the days column and the ranking).
  7 | 
  8 | SET LINESIZE 200
  9 | SET PAGESIZE 100
 10 | 
 11 | COLUMN CAR_CATEGORY  FORMAT A12
 12 | COLUMN CARS_OWNED    FORMAT 999
 13 | COLUMN RENTALS_COUNT FORMAT 9999
 14 | COLUMN TOTAL_DAYS    FORMAT 99999
 15 | COLUMN TOTAL_REVENUE FORMAT 99999990.99
 16 | COLUMN AVG_COST      FORMAT 99999990.99
 17 | 
 18 | SELECT ca.Category                                        AS car_category,
 19 |        COUNT(DISTINCT ca.CarID)                           AS cars_owned,
 20 |        COUNT(r.RentalID)                                  AS rentals_count,
 21 |        NVL(SUM(CEIL(r.ReturnDate - r.RentalDate)), 0)     AS total_days,
 22 |        NVL(SUM(r.Cost), 0)                                AS total_revenue,
 23 |        NVL(ROUND(AVG(r.Cost), 2), 0)                      AS avg_cost
 24 | FROM   CARS ca
 25 |        LEFT JOIN RENTALS r ON r.CarID  = ca.CarID
 26 |                           AND r.Status <> 'CANCELLED'
 27 | GROUP  BY ca.Category
 28 | ORDER  BY total_revenue DESC;
```


## 14_views_output.sql

```sql
  1 | -- File 14 - Output of the two views (part h)
  2 | -- Run as USER1
  3 | SET LINESIZE 200
  4 | SET PAGESIZE 100
  5 | 
  6 | COLUMN CUSTOMER_NAME FORMAT A16
  7 | COLUMN CAR_MODEL     FORMAT A18
  8 | COLUMN CAR_CATEGORY  FORMAT A12
  9 | COLUMN STATUS        FORMAT A10
 10 | COLUMN RENTAL_DAYS   FORMAT 9999
 11 | COLUMN COST          FORMAT 99999990.99
 12 | COLUMN TOTAL_COST    FORMAT 99999990.99
 13 | 
 14 | PROMPT SELECT * FROM V_RENTALS_DETAILS
 15 | SELECT * FROM V_RENTALS_DETAILS ORDER BY RentalID;
 16 | 
 17 | PROMPT SELECT * FROM V_RENTALS_SUMMARY
 18 | SELECT * FROM V_RENTALS_SUMMARY ORDER BY Car_Category;
```


## 15_blocking_demo.sql

```sql
  1 | -- File 15 - Blocking demonstration (part i)
  2 | -- Three SQL*Plus windows are needed. Run the steps in order,
  3 | -- one block per window. Do NOT paste the whole file at once.
  4 | --   Session A : USER1  (the blocker)
  5 | --   Session B : USER2  (the waiter)
  6 | --   Session C : MANAGER_USER or SYS (the observer)
  7 | -- Password of USER2 is User2#456 after file 09.
  8 | 
  9 | -- SESSION A  (USER1)
 10 | -- CONNECT USER1/User1#123@localhost:1521/FREEPDB1
 11 | 
 12 | -- Step 1: lock one row of the transaction table, no commit
 13 | UPDATE RENTALS
 14 | SET    Cost = Cost + 100
 15 | WHERE  RentalID = 3;
 16 | 
 17 | SELECT SID, SERIAL#, USERNAME FROM V$SESSION
 18 | WHERE  SID = SYS_CONTEXT('USERENV','SID');
 19 | -- ^ USER1 needs SELECT on V_$SESSION for this line; if it is not
 20 | --   granted, just read the SID of session A from session C below.
 21 | 
 22 | -- Do not commit yet.
 23 | 
 24 | -- SESSION B  (USER2)
 25 | -- CONNECT USER2/User2#456@localhost:1521/FREEPDB1
 26 | 
 27 | -- Step 2: the same row -> this statement hangs (it waits)
 28 | UPDATE USER1.RENTALS
 29 | SET    Cost = Cost + 50
 30 | WHERE  RentalID = 3;
 31 | -- the prompt does not come back: session B is BLOCKED
 32 | 
 33 | -- SESSION C  (MANAGER_USER / SYS)
 34 | -- CONNECT MANAGER_USER/Manager#123@localhost:1521/FREEPDB1
 35 | 
 36 | -- Step 3: identify the blocker and the waiter
 37 | SET LINESIZE 220
 38 | SET PAGESIZE 60
 39 | COLUMN USERNAME FORMAT A12
 40 | COLUMN EVENT    FORMAT A32
 41 | COLUMN ROLE     FORMAT A16
 42 | 
 43 | SELECT s.USERNAME,
 44 |        s.SID,
 45 |        s.SERIAL#,
 46 |        s.EVENT,
 47 |        s.BLOCKING_SESSION,
 48 |        CASE WHEN s.BLOCKING_SESSION IS NULL THEN 'BLOCKER (holds lock)'
 49 |             ELSE 'WAITING (blocked)' END AS ROLE
 50 | FROM   V$SESSION s
 51 | WHERE  s.USERNAME IN ('USER1','USER2')
 52 | ORDER  BY s.BLOCKING_SESSION NULLS FIRST;
 53 | 
 54 | -- Expected:  USER2 -> EVENT = 'enq: TX - row lock contention'
 55 | --                     BLOCKING_SESSION = SID of USER1
 56 | --            USER1 -> BLOCKING_SESSION is NULL  => the blocker
 57 | 
 58 | -- same information, written as an explicit blocker/waiter pair:
 59 | COLUMN BLOCKER_USER FORMAT A12
 60 | COLUMN WAITER_USER  FORMAT A12
 61 | SELECT b.USERNAME AS blocker_user, b.SID AS blocker_sid, b.SERIAL# AS blocker_serial,
 62 |        w.USERNAME AS waiter_user,  w.SID AS waiter_sid,  w.SERIAL#  AS waiter_serial,
 63 |        w.EVENT
 64 | FROM   V$SESSION w
 65 |        JOIN V$SESSION b ON b.SID = w.BLOCKING_SESSION
 66 | WHERE  w.BLOCKING_SESSION IS NOT NULL;
 67 | 
 68 | -- SESSION A  (USER1)
 69 | -- Step 4: release the lock
 70 | COMMIT;
 71 | -- -> session B's UPDATE finishes immediately ("1 row updated")
 72 | 
 73 | -- SESSION B  (USER2)
 74 | -- Step 5: tidy up
 75 | COMMIT;
 76 | 
 77 | SELECT RentalID, Cost FROM USER1.RENTALS WHERE RentalID = 3;
```


## 16_deadlock_demo.sql

```sql
  1 | -- File 16 - Deadlock demonstration (part j)
  2 | --           RENTALS (transaction table) vs CARS (reference table)
  3 | -- Two SQL*Plus windows. Run the steps strictly in this order.
  4 | --   Session A : USER1
  5 | --   Session B : USER2   (password User2#456 after file 09)
  6 | -- Row A = RENTALS.RentalID = 5   Row R = CARS.CarID = 4
  7 | -- Make sure no other session holds a lock on those two rows
  8 | -- (commit / rollback the blocking demo first).
  9 | 
 10 | -- Step 1: SESSION A (USER1)
 11 | -- CONNECT USER1/User1#123@localhost:1521/FREEPDB1
 12 | UPDATE RENTALS
 13 | SET    Status = 'RETURNED'
 14 | WHERE  RentalID = 5;        -- row A locked, no commit
 15 | 
 16 | -- Step 2: SESSION B (USER2)
 17 | -- CONNECT USER2/User2#456@localhost:1521/FREEPDB1
 18 | UPDATE USER1.CARS
 19 | SET    DailyRate = DailyRate + 25
 20 | WHERE  CarID = 4;           -- row R locked, no commit
 21 | 
 22 | -- Step 3: SESSION A (USER1)
 23 | UPDATE CARS
 24 | SET    DailyRate = DailyRate + 10
 25 | WHERE  CarID = 4;           -- waits for session B
 26 | 
 27 | -- Step 4: SESSION B (USER2)
 28 | UPDATE USER1.RENTALS
 29 | SET    Cost = Cost + 10
 30 | WHERE  RentalID = 5;        -- waits for session A  -> DEADLOCK
 31 | 
 32 | -- Within a few seconds ONE of the two sessions gets:
 33 | --   ORA-00060: deadlock detected while waiting for resource
 34 | -- Oracle rolls back only the FAILED STATEMENT, not the whole
 35 | -- transaction, so both sessions still hold their first lock.
 36 | 
 37 | -- Step 5: BOTH SESSIONS
 38 | -- in the session that received ORA-00060:
 39 | ROLLBACK;
 40 | -- then in the other session:
 41 | ROLLBACK;
 42 | 
 43 | -- proof that nothing was changed
 44 | SELECT RentalID, Cost, Status FROM USER1.RENTALS WHERE RentalID = 5;
 45 | SELECT CarID, Model, DailyRate FROM USER1.CARS   WHERE CarID = 4;
 46 | 
 47 | -- Optional (SYS): the deadlock is also written to the alert log
 48 | -- and to a trace file:
 49 | -- SELECT VALUE FROM V$DIAG_INFO WHERE NAME = 'Default Trace File';
```


## 17_trigger_demo_user2.sql

```sql
  1 | -- File 17 - Trigger demonstration, DML part (part k)
  2 | -- Run as USER2   (proves the trigger writes into USER1's log
  3 | --                    although USER2 has NO privilege on it)
  4 | --           CONNECT USER2/User2#456@localhost:1521/FREEPDB1
  5 | -- Then read the log with file 18 as USER1.
  6 | 
  7 | SET LINESIZE 200
  8 | SET PAGESIZE 100
  9 | 
 10 | -- 1. one new INSERT
 11 | INSERT INTO USER1.RENTALS (RentalID, CarID, CustomerID, RentalDate, ReturnDate, Cost, Status)
 12 | VALUES (USER1.SEQ_RENTAL.NEXTVAL, 2, 3, DATE '2026-12-26', DATE '2026-12-29', 1200.00, 'ACTIVE');
 13 | 
 14 | -- 2. one UPDATE
 15 | UPDATE USER1.RENTALS
 16 | SET    Status = 'RETURNED'
 17 | WHERE  RentalID = 3;
 18 | 
 19 | COMMIT;
 20 | 
 21 | SELECT RentalID, CarID, CustomerID, Cost, Status
 22 | FROM   USER1.RENTALS
 23 | ORDER  BY RentalID;
```


## 18_trigger_log_user1.sql

```sql
  1 | -- File 18 - Trigger log contents (part k)
  2 | -- Run as USER1   (the owner of RENTALS_LOG)
  3 | --           CONNECT USER1/User1#123@localhost:1521/FREEPDB1
  4 | 
  5 | SET LINESIZE 200
  6 | SET PAGESIZE 100
  7 | COLUMN ACTIONTYPE FORMAT A10
  8 | COLUMN ACTIONTIME FORMAT A32
  9 | 
 10 | PROMPT RENTALS_LOG : every INSERT and UPDATE on RENTALS
 11 | SELECT LogID, RentalID, ActionType, ActionTime
 12 | FROM   RENTALS_LOG
 13 | ORDER  BY LogID;
 14 | 
 15 | PROMPT the two rows written by file 17 (the newest ones)
 16 | SELECT LogID, RentalID, ActionType, ActionTime
 17 | FROM   RENTALS_LOG
 18 | ORDER  BY LogID DESC
 19 | FETCH FIRST 2 ROWS ONLY;
 20 | 
 21 | PROMPT count per action type
 22 | SELECT ActionType, COUNT(*) AS Rows_Logged
 23 | FROM   RENTALS_LOG
 24 | GROUP  BY ActionType;
```
