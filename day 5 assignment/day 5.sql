

/*
    SET 1 - RETAIL INVENTORY MANAGEMENT
    DBMS Assignment
Business Scenario

A retailer keeps stock in a single spreadsheet (SKU, product name, category, supplier name, supplier
phone, warehouse, quantity, reorder level).

Tasks

1. Normalise the spreadsheet to 3NF, list the insert, update and delete anomalies in the original and
draw the ER diagram.
2. Write the MySQL script that creates the schema with InnoDB tables, primary keys, foreign keys,
UNIQUE, CHECK (quantity >= 0), DEFAULT and referential actions (ON DELETE RESTRICT / ON
UPDATE CASCADE).
3. Insert at least 10 rows per table; demonstrate four deliberately failing inserts (duplicate key, missing
parent, negative quantity, NULL in a mandatory column).
4. Use UPDATE and DELETE with WHERE to correct a supplier phone number and remove
discontinued SKUs; show the SELECT before and after.
5. Explore the system databases (information_schema, mysql, performance_schema, sys) and list the
tables of your schema from information_schema with their engine and row count.

Deliverables schema.sql, seed_data.sql, the ER diagram and the failing-insert evidence.

*/



-- TASK 1:
/*
    The original spreadsheet contained product details,
    supplier details, warehouse details and stock information
    in a single table.

    Keeping all this information in one table can lead to
    data redundancy and insertion, update and deletion anomalies.

    To avoid these problems, the table is divided into four
    separate tables:

    1. Supplier
    2. Warehouse
    3. Product
    4. Inventory

    1NF:
    All columns contain atomic values. There are no repeating
    groups or multiple values in a single column.

    2NF:
    The Inventory table has a composite primary key consisting
    of sku and warehouse_id. The quantity and reorder_level
    depend on the complete composite key.

    3NF:
    Supplier information is stored separately in the Supplier
    table, and warehouse information is stored in the Warehouse
    table. Non-key attributes depend only on their respective
    primary keys.

    This decomposition reduces redundancy and maintains
    data consistency.


    ANOMALIES IN THE ORIGINAL TABLE:

    1. Insertion Anomaly:
       We cannot store a new supplier's details unless a
       product is associated with that supplier.

    2. Update Anomaly:
       If a supplier changes their phone number, we may have
       to update it in multiple rows. Missing an update can
       result in inconsistent data.

    3. Deletion Anomaly:
       If we delete the only product supplied by a supplier,
       the supplier's information may also be lost.
*/



-- TASK 2: CREATING THE DATABASE AND ER STRUCTURE



CREATE DATABASE retail_db;
USE retail_db;

CREATE TABLE Supplier (
    supplier_id INT PRIMARY KEY,
    supplier_name VARCHAR(100) NOT NULL,
    supplier_phone VARCHAR(15) UNIQUE
) ENGINE = InnoDB;

CREATE TABLE Warehouse (
    warehouse_id INT PRIMARY KEY,
    warehouse_name VARCHAR(100) NOT NULL UNIQUE
) ENGINE = InnoDB;


CREATE TABLE Product (
    sku VARCHAR(20) PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL,
    supplier_id INT NOT NULL,

    FOREIGN KEY (supplier_id)
    REFERENCES Supplier(supplier_id)
);

CREATE TABLE Inventory (
    sku VARCHAR(20),
    warehouse_id INT,
    quantity INT NOT NULL DEFAULT 0,
    reorder_level INT NOT NULL DEFAULT 5,

    PRIMARY KEY (sku, warehouse_id),

    CONSTRAINT chk_quantity
    CHECK (quantity >= 0),

    CONSTRAINT fk_inventory_product
    FOREIGN KEY (sku)
    REFERENCES Product(sku),

    CONSTRAINT fk_inventory_warehouse
    FOREIGN KEY (warehouse_id)
    REFERENCES Warehouse(warehouse_id)
) ;


/*
    ER DIAGRAM EXPLANATION:

    Supplier to Product:
    One supplier can supply multiple products, but each product
    is associated with one supplier. This is a one-to-many
    relationship.

    Product to Inventory:
    One product can have inventory records in multiple
    warehouses. This is a one-to-many relationship.

    Warehouse to Inventory:
    One warehouse can store multiple products. This is also
    a one-to-many relationship.

    Product and Warehouse:
    These two entities have a many-to-many relationship.
    The Inventory table acts as the connecting table.

    PRIMARY KEYS:
    Supplier       - supplier_id
    Warehouse      - warehouse_id
    Product        - sku
    Inventory      - sku and warehouse_id (composite key)

    FOREIGN KEYS:
    Product.supplier_id references Supplier.supplier_id.
    Inventory.sku references Product.sku.
    Inventory.warehouse_id references Warehouse.warehouse_id.
*/


-- =========================================================
-- TASK 3: INSERTING SAMPLE DATA
-- =========================================================

-- Inserting 10 supplier records.

INSERT INTO Supplier VALUES
(1, 'ABC Suppliers', '9876543210'),
(2, 'XYZ Suppliers', '9123456780'),
(3, 'PQR Suppliers', '9876500001'),
(4, 'LMN Suppliers', '9876500002'),
(5, 'DEF Suppliers', '9876500003'),
(6, 'GHI Suppliers', '9876500004'),
(7, 'JKL Suppliers', '9876500005'),
(8, 'MNO Suppliers', '9876500006'),
(9, 'RST Suppliers', '9876500007'),
(10, 'UVW Suppliers', '9876500008');


-- Inserting 10 warehouse records.

INSERT INTO Warehouse VALUES
(1, 'Chennai'),
(2, 'Bangalore'),
(3, 'Mumbai'),
(4, 'Delhi'),
(5, 'Hyderabad'),
(6, 'Pune'),
(7, 'Kochi'),
(8, 'Coimbatore'),
(9, 'Kolkata'),
(10, 'Jaipur');


-- Inserting 10 product records.
-- Each product is linked to an existing supplier.

INSERT INTO Product VALUES
('P101', 'Laptop', 'Electronics', 1),
('P102', 'Mouse', 'Accessories', 2),
('P103', 'Keyboard', 'Accessories', 1),
('P104', 'Monitor', 'Electronics', 2),
('P105', 'Printer', 'Electronics', 3),
('P106', 'Headphones', 'Accessories', 4),
('P107', 'Tablet', 'Electronics', 5),
('P108', 'Webcam', 'Accessories', 6),
('P109', 'Speaker', 'Electronics', 7),
('P110', 'Router', 'Networking', 8);


-- Inserting 10 inventory records.
-- Each record connects an existing product with a warehouse.

INSERT INTO Inventory VALUES
('P101', 1, 20, 5),
('P102', 1, 50, 10),
('P103', 2, 30, 8),
('P104', 2, 15, 5),
('P105', 3, 25, 5),
('P106', 4, 40, 10),
('P107', 5, 18, 5),
('P108', 6, 35, 8),
('P109', 7, 22, 5),
('P110', 8, 28, 6);


-- Displaying all the inserted records.

SELECT * FROM Supplier;
SELECT * FROM Warehouse;
SELECT * FROM Product;
SELECT * FROM Inventory;


-- TASK 4: TESTING CONSTRAINTS USING INVALID INSERTS

-- 1. Duplicate Primary Key

INSERT INTO Supplier
VALUES (1, 'Duplicate Supplier', '9000000001');

-- 2. Foreign Key Violation

INSERT INTO Product
VALUES ('P999', 'Smartphone', 'Electronics', 999);


-- 3. CHECK Constraint Violation

INSERT INTO Inventory
VALUES ('P101', 1, -10, 5);


-- 4. NOT NULL Constraint Violation

INSERT INTO Supplier
VALUES (11, NULL, '9000000002');


-- TASK 5: UPDATING SUPPLIER INFORMATION



-- Displaying supplier details before updating.

SELECT *
FROM Supplier
WHERE supplier_id = 1;


-- Updating the phone number of supplier 1.

UPDATE Supplier
SET supplier_phone = '9999999999'
WHERE supplier_id = 1;


-- Displaying supplier details after updating.

SELECT *
FROM Supplier
WHERE supplier_id = 1;



-- TASK 6: DELETING A DISCONTINUED PRODUCT


-- Checking the product before deletion.

SELECT *
FROM Product
WHERE sku = 'P110';


-- Deleting the related inventory record first.

DELETE FROM Inventory
WHERE sku = 'P110';


-- Deleting the discontinued product.

DELETE FROM Product
WHERE sku = 'P110';


-- Checking whether the product has been deleted.

SELECT *
FROM Product
WHERE sku = 'P110';


-- Checking the remaining inventory records.

SELECT *
FROM Inventory;


-- TASK 7: EXPLORING MYSQL SYSTEM DATABASES


/*
    MySQL provides system databases that store information
    about the server, database objects, users and performance.

    The four important system databases are:

    1. information_schema
       Contains metadata about databases, tables, columns,
       constraints and other database objects.

    2. mysql
       Stores user accounts, privileges and server-related
       information.

    3. performance_schema
       Collects information about server execution and
       performance.

    4. sys
       Provides simplified views that help in analysing
       MySQL performance.
*/


-- Displaying the available databases.

SHOW DATABASES;


-- 1. Exploring information_schema.

-- Displaying the tables present in retail_db.

SELECT *
FROM information_schema.tables
WHERE table_schema = 'retail_db';


-- Displaying table names, storage engines and estimated rows.

SELECT
    table_name,
    engine,
    table_rows
FROM information_schema.tables
WHERE table_schema = 'retail_db';


-- Displaying column information of the Product table.

SELECT
    column_name,
    data_type,
    is_nullable,
    column_key
FROM information_schema.columns
WHERE table_schema = 'retail_db'
AND table_name = 'Product';


-- 2. Exploring the mysql database.

-- Displaying MySQL user accounts.
-- Access may depend on the privileges of the current user.

SELECT user, host
FROM mysql.user;


-- 3. Exploring performance_schema.

-- Displaying information about MySQL server threads.

SELECT *
FROM performance_schema.threads;


-- 4. Exploring the sys database.

-- Displaying SQL statement performance information.

SELECT *
FROM sys.statement_analysis;






