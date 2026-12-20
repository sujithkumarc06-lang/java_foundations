 # Day 9 – Set 3: Telecom Low-Balance Follow-up

/*
Business Scenario

A telecom operator must notify prepaid subscribers whose balance is below a threshold.

Tasks

1. Create vw_prepaid_subscribers and vw_recharge_summary; use a view to hide postpaid users and sensitive columns.
2. Write sp_recharge with validation of amount and plan, transactional update of the balance and an insert into the recharge history; return the new balance as an OUT parameter.
3. Create fn_validity_days_left and use it in a query.
4. Use a cursor with a NOT FOUND handler to insert a notification row for every subscriber below 50 units; then do the same with one INSERT ... SELECT and compare the execution time.
5. Show an error handled with DECLARE ... HANDLER FOR SQLEXCEPTION and SIGNAL.

Deliverables:
views.sql, procedures.sql, cursor.sql and the timing comparison.
*/

-- DATABASE AND TABLE CREATION

CREATE DATABASE telecom_db;

USE telecom_db;

CREATE TABLE plans (
    plan_id INT PRIMARY KEY,
    plan_name VARCHAR(50),
    plan_amount DECIMAL(10,2)
);

CREATE TABLE subscribers (
    subscriber_id INT PRIMARY KEY,
    subscriber_name VARCHAR(50),
    phone_number VARCHAR(15),
    email VARCHAR(100),
    subscriber_type VARCHAR(20),
    balance DECIMAL(10,2),
    plan_id INT,
    validity_date DATE,
    FOREIGN KEY (plan_id) REFERENCES plans(plan_id)
) ENGINE = InnoDB;

CREATE TABLE recharge_history (
    recharge_id INT PRIMARY KEY,
    subscriber_id INT,
    plan_id INT,
    recharge_amount DECIMAL(10,2),
    recharge_date DATE,
    FOREIGN KEY (subscriber_id) REFERENCES subscribers(subscriber_id),
    FOREIGN KEY (plan_id) REFERENCES plans(plan_id)
) ENGINE = InnoDB;

CREATE TABLE notifications (
    notification_id INT PRIMARY KEY AUTO_INCREMENT,
    subscriber_id INT,
    message VARCHAR(200),
    notification_date DATE,
    FOREIGN KEY (subscriber_id) REFERENCES subscribers(subscriber_id)
) ENGINE = InnoDB;


-- INSERT SAMPLE DATA

INSERT INTO plans VALUES
(1, 'Basic', 99),
(2, 'Standard', 199),
(3, 'Premium', 299);

INSERT INTO subscribers VALUES
(101, 'Arun', '9876543210', 'arun@gmail.com', 'Prepaid', 30, 1, '2027-01-15'),
(102, 'Bala', '9876543211', 'bala@gmail.com', 'Prepaid', 100, 2, '2027-02-10'),
(103, 'Charan', '9876543212', 'charan@gmail.com', 'Postpaid', 500, 3, '2027-01-20'),
(104, 'Deepak', '9876543213', 'deepak@gmail.com', 'Prepaid', 20, 1, '2026-12-25'),
(105, 'Ezhil', '9876543214', 'ezhil@gmail.com', 'Prepaid', 45, 2, '2027-03-10');

INSERT INTO recharge_history VALUES
(1, 101, 1, 99, '2026-11-20'),
(2, 102, 2, 199, '2026-11-25'),
(3, 104, 1, 99, '2026-11-28'),
(4, 105, 2, 199, '2026-12-01');

show tables;
select * from notifications;
select * from recharge_history;
select * from subscribers;
select * from plans;

-- TASK 1: Create vw_prepaid_subscribers and vw_recharge_summary. Hide postpaid subscribers and sensitive columns using views.
create view vw_prepaid_subscribers as
select subscriber_name
from subscribers;
select * from vw_prepaid_subscribers;

create view vw_recharge_summary as
select s.subscriber_name, p.recharge_amount
from subscribers s
inner join recharge_history p
on s.subscriber_id = p.subscriber_id;
select * from vw_recharge_summary;

-- TASK 2: Write sp_recharge with IN parameters and an OUT parameter. 
-- Validate recharge amount and plan, update subscriber balance and insert recharge history inside a transaction using an exception handler.
DELIMITER //

CREATE PROCEDURE sp_recharge(
    IN id INT,
    IN amount DECIMAL(10,2),
    IN plan INT,
    OUT status VARCHAR(20)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET status = 'FAILED';
    END;

    START TRANSACTION;

    IF amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid recharge amount';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM plans
        WHERE plan_id = plan
        AND plan_amount = amount
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid plan';
    END IF;

    UPDATE subscribers
    SET balance = balance + amount
    WHERE subscriber_id = id
    AND subscriber_type = 'Prepaid';

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid subscriber';
    END IF;

    INSERT INTO recharge_history
    (recharge_id, subscriber_id, plan_id, recharge_amount, recharge_date)
    VALUES (
        (SELECT COALESCE(MAX(recharge_id), 0) + 1 FROM recharge_history),
        id, plan, amount, CURDATE()
    );

    SELECT balance INTO @new_balance
    FROM subscribers
    WHERE subscriber_id = id;

    SET status = 'SUCCESS';

    COMMIT;

END //

DELIMITER ;

-- TASK 3: Create fn_validity_days_left and use it inside a SELECT query.

DELIMITER //

CREATE FUNCTION fn_validity_days_left(validity DATE)
RETURNS INT
DETERMINISTIC
NO SQL
BEGIN
    RETURN DATEDIFF(validity, CURDATE());
END //

DELIMITER ;

SELECT
    subscriber_id,
    subscriber_name,
    validity_date,
    fn_validity_days_left(validity_date) AS days_left
FROM subscribers;


-- TASK 4: Create a cursor-based procedure with a NOT FOUND handler to insert notifications for subscribers whose balance is below 50 units. Rewrite using INSERT ... SELECT.

DELIMITER //

CREATE PROCEDURE sp_low_balance_cursor()
BEGIN
    DECLARE finished INT DEFAULT 0;
    DECLARE sid INT;

    DECLARE sub_cursor CURSOR FOR
        SELECT subscriber_id
        FROM subscribers
        WHERE subscriber_type = 'Prepaid'
        AND balance < 50;

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET finished = 1;

    OPEN sub_cursor;

    read_loop: LOOP

        FETCH sub_cursor INTO sid;

        IF finished = 1 THEN
            LEAVE read_loop;
        END IF;

        INSERT INTO notifications
        (subscriber_id, message, notification_date)
        VALUES
        (sid, 'Low balance alert', CURDATE());

    END LOOP;

    CLOSE sub_cursor;

END //

DELIMITER ;

CALL sp_low_balance_cursor();




INSERT INTO notifications
(subscriber_id, message, notification_date)
SELECT
    subscriber_id,
    'Low balance alert',
    CURDATE()
FROM subscribers
WHERE subscriber_type = 'Prepaid'
AND balance < 50;




SET @start_time = NOW(6);

CALL sp_low_balance_cursor();

SET @cursor_time = TIMESTAMPDIFF(MICROSECOND, @start_time, NOW(6));

SET @start_time = NOW(6);

INSERT INTO notifications
(subscriber_id, message, notification_date)
SELECT
    subscriber_id,
    'Low balance alert',
    CURDATE()
FROM subscribers
WHERE subscriber_type = 'Prepaid'
AND balance < 50;

SET @set_time = TIMESTAMPDIFF(MICROSECOND, @start_time, NOW(6));

SELECT
    @cursor_time AS cursor_time_microseconds,
    @set_time AS set_based_time_microseconds;


-- TASK 5: Demonstrate DECLARE ... HANDLER FOR SQLEXCEPTION and SIGNAL SQLSTATE '45000'.

DELIMITER //

CREATE PROCEDURE sp_validate_recharge(IN amount DECIMAL(10,2))
BEGIN

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SELECT 'Recharge failed' AS message;
    END;

    IF amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid recharge amount';
    END IF;

    SELECT 'Recharge amount is valid' AS message;

END //

DELIMITER ;

CALL sp_validate_recharge(100);

CALL sp_validate_recharge(-10);