
-- Set 1: Retail Price Change Audit

CREATE DATABASE retail_db;
USE retail_db;

-- Table creation

CREATE TABLE product_price (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(50),
    cost DECIMAL(10,2),
    price DECIMAL(10,2)
);

CREATE TABLE price_audit (
    audit_id INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT,
    old_price DECIMAL(10,2),
    new_price DECIMAL(10,2),
    changed_by VARCHAR(100),
    changed_at TIMESTAMP
);

-- Sample data

INSERT INTO product_price VALUES
(1, 'Laptop', 40000, 45000),
(2, 'Mouse', 300, 500),
(3, 'Keyboard', 700, 1000),
(4, 'Monitor', 8000, 9500),
(5, 'Printer', 5000, 6000);

-- Task 1: AFTER UPDATE trigger to record price changes

DELIMITER //

CREATE TRIGGER trg_after_price_update
AFTER UPDATE ON product_price
FOR EACH ROW
BEGIN
    IF OLD.price <> NEW.price THEN
        INSERT INTO price_audit
        (product_id, old_price, new_price, changed_by, changed_at)
        VALUES
        (OLD.product_id, OLD.price, NEW.price, USER(), NOW());
    END IF;
END //

-- Task 2: BEFORE UPDATE trigger to reject prices below cost

CREATE TRIGGER trg_before_price_update
BEFORE UPDATE ON product_price
FOR EACH ROW
BEGIN
    IF NEW.price < NEW.cost THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Selling price cannot be below cost';
    END IF;
END //

DELIMITER ;

-- Task 3: Test single-row update

UPDATE product_price
SET price = 47000
WHERE product_id = 1;

SELECT * FROM price_audit;

-- Test multi-row update

UPDATE product_price
SET price = price + 100
WHERE product_id IN (2, 3, 4);

SELECT * FROM price_audit;

-- Test invalid update

UPDATE product_price
SET price = 200
WHERE product_id = 2;

-- Verify product price and audit records

SELECT * FROM product_price;
SELECT * FROM price_audit;

-- Task 4: Risks of triggers

-- 1. Hidden logic: Trigger operations execute automatically,
-- making it difficult to identify where data changes originate.

-- 2. Cascading effects: One database operation may activate
-- additional triggers and cause unexpected changes.

-- Application code is better for complex workflows involving
-- external APIs, multiple services or user interactions.

-- Task 5: List all triggers in the schema

SELECT
    TRIGGER_NAME,
    EVENT_MANIPULATION,
    EVENT_OBJECT_TABLE,
    ACTION_TIMING
FROM information_schema.TRIGGERS
WHERE TRIGGER_SCHEMA = 'retail_db';
