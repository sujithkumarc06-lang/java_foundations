-- SET 3: RETAIL RETURNS AND REFUNDS
-- Business Scenario:
-- The retailer wants to analyse returns, refunds, products, customers and stores.
--
-- Tasks:
-- 1. Solve ten business questions using SQL JOINs.
-- 2. Demonstrate the NULL pitfall with NOT IN and correct it with NOT EXISTS.
-- 3. Use ANY and ALL to compare each store's refund with the refunds of other stores in its region.
-- 4. Write two nested subqueries and include the execution results.
-- 5. Explain how each of the ten solutions would change if the data volume grew a hundred times.
--
-- Deliverables:
-- advanced_reports.sql
-- Explanation note


-- DATABASE CREATION

CREATE DATABASE retail_returns;

USE retail_returns;


-- TABLE CREATION

CREATE TABLE Customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(50),
    city VARCHAR(50)
);

CREATE TABLE Stores (
    store_id INT PRIMARY KEY,
    store_name VARCHAR(50),
    region VARCHAR(50)
);

CREATE TABLE Employees (
    employee_id INT PRIMARY KEY,
    employee_name VARCHAR(50),
    manager_id INT,
    store_id INT,
    FOREIGN KEY (manager_id) REFERENCES Employees(employee_id),
    FOREIGN KEY (store_id) REFERENCES Stores(store_id)
);

CREATE TABLE Products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(50),
    category VARCHAR(50),
    price DECIMAL(10,2)
);

CREATE TABLE Sales (
    sale_id INT PRIMARY KEY,
    customer_id INT,
    store_id INT,
    product_id INT,
    employee_id INT,
    sale_date DATE,
    quantity INT,
    total_amount DECIMAL(10,2),
    FOREIGN KEY (customer_id) REFERENCES Customers(customer_id),
    FOREIGN KEY (store_id) REFERENCES Stores(store_id),
    FOREIGN KEY (product_id) REFERENCES Products(product_id),
    FOREIGN KEY (employee_id) REFERENCES Employees(employee_id)
);

CREATE TABLE Returns (
    return_id INT PRIMARY KEY,
    sale_id INT,
    return_date DATE,
    return_quantity INT,
    reason VARCHAR(100),
    FOREIGN KEY (sale_id) REFERENCES Sales(sale_id)
);

CREATE TABLE Refunds (
    refund_id INT PRIMARY KEY,
    return_id INT,
    refund_date DATE,
    refund_amount DECIMAL(10,2),
    FOREIGN KEY (return_id) REFERENCES Returns(return_id)
);


-- DATA INSERTION

INSERT INTO Customers VALUES
(1, 'Arun', 'Chennai'),
(2, 'Bala', 'Coimbatore'),
(3, 'Charan', 'Madurai'),
(4, 'Divya', 'Chennai'),
(5, 'Esha', 'Salem'),
(6, 'Farhan', 'Trichy');

INSERT INTO Stores VALUES
(101, 'Chennai Central', 'South'),
(102, 'Coimbatore Store', 'South'),
(103, 'Bangalore Store', 'West'),
(104, 'Mumbai Store', 'West'),
(105, 'Delhi Store', 'North');

INSERT INTO Employees VALUES
(1, 'Kumar', NULL, 101),
(2, 'Ravi', 1, 101),
(3, 'Priya', NULL, 102),
(4, 'Sneha', 3, 102),
(5, 'Rahul', NULL, 103),
(6, 'Meena', 5, 103);

INSERT INTO Products VALUES
(201, 'Laptop', 'Electronics', 50000),
(202, 'Mobile', 'Electronics', 20000),
(203, 'Chair', 'Furniture', 5000),
(204, 'Table', 'Furniture', 8000),
(205, 'Headphones', 'Accessories', 3000),
(206, 'Keyboard', 'Accessories', 1500);

INSERT INTO Sales VALUES
(301, 1, 101, 201, 2, '2026-01-10', 2, 100000),
(302, 2, 102, 202, 4, '2026-01-12', 3, 60000),
(303, 3, 103, 203, 6, '2026-01-15', 4, 20000),
(304, 4, 101, 204, 2, '2026-01-18', 2, 16000),
(305, 5, 104, 205, 5, '2026-01-20', 5, 15000),
(306, 6, 102, 206, 4, '2026-01-22', 4, 6000),
(307, 1, 103, 202, 6, '2026-02-01', 1, 20000),
(308, 2, 104, 201, 5, '2026-02-05', 1, 50000);

INSERT INTO Returns VALUES
(401, 301, '2026-01-15', 1, 'Damaged product'),
(402, 302, '2026-01-18', 1, 'Wrong product'),
(403, 303, '2026-01-20', 2, 'Defective product'),
(404, 304, '2026-01-25', 1, 'Changed mind'),
(405, 305, '2026-01-28', 2, 'Damaged product'),
(406, 307, '2026-02-05', 1, 'Wrong product');

INSERT INTO Refunds VALUES
(501, 401, '2026-01-17', 50000),
(502, 403, '2026-01-22', 10000),
(503, 404, '2026-01-27', 8000),
(504, 405, '2026-01-30', 6000),
(505, 406, '2026-02-07', 20000);

show tables;
select * from customers;
select * from employees;
select * from products;
select * from refunds;
select * from returns;
select * from sales;
select * from stores;

-- TEN BUSINESS QUESTIONS


-- 1. Find all products whose return rate is greater than 10% of their total sold quantity.
select p.product_id, p.product_name,
 (sum(r.return_quantity) / sum(s.quantity)) * 100 as return_rate
from sales s
inner join products p 
on p.product_id = s.product_id
left join returns r
on r.sale_id = s.sale_id
group by p.product_id, p.product_name
having return_rate > 10;


-- 2. Find customers who have returned products but have not received any refund.
-- Demonstrate the NULL pitfall using NOT IN and correct it using NOT EXISTS.
select c.customer_id, c.customer_name
from customers c
inner join sales s
on c.customer_id = s.customer_id
inner join returns r
on r.sale_id = s.sale_id
where not exists (select 1 from refunds re where re.return_id = r.return_id);


-- 3. Find the store with the highest total refund amount.
select s.store_id, s.store_name, s.region, refund_total
from stores s 
inner join (
	select sa.store_id, sum(rf_am) as refund_total
	from sales sa
	inner join (
		select ret.sale_id, rf.refund_amount as rf_am
        from returns ret 
        inner join refunds rf
        on ret.return_id = rf.return_id
	) sa1 
    on sa.sale_id = sa1.sale_id
    group by sa.store_id
) s1 on s.store_id = s1.store_id
order by refund_total desc 
limit 1;

-- 4. Display all employees along with their respective managers' names using a SELF JOIN.
select emp.employee_name as emp_name, emp1.employee_name as manager_name
from employees emp
left join employees emp1
on emp1.employee_id = emp.manager_id;

-- 5. Find the total number of returns and total refund amount for each product.
select p.product_id, p.product_name, p1.q_ret, p1.total_ref
from products p
left join (
	select s.product_id , sum(s1.quantity) as q_ret, sum(s1.re_amount) as total_ref
    from sales s
    inner join (
		select ret.sale_id, ret.return_quantity as quantity, ref.refund_amount as re_amount
        from returns ret
        left join refunds ref
        on ret.return_id = ref.return_id
    ) s1 
    on s.sale_id = s1.sale_id
    group by s.product_id
) as p1
on p.product_id = p1.product_id;

-- 6. Find customers who have purchased products from more than one store.
select c.customer_id, c.customer_name, c1.store_c
from customers c
inner join (
	select s.customer_id, count(distinct store_id) as store_c
    from sales s
    group by s.customer_id
) c1
on c.customer_id = c1.customer_id
where c1.store_c > 1;

-- 7. Find products that have never been returned using NOT EXISTS.
select product_id, product_name
from products
where product_id not in (
	select product_id
    from sales s
    where exists (select 1 from returns re where re.sale_id = s.sale_id)
);

-- 8. Find stores whose total refund amount is greater than the average refund amount of all stores using a nested subquery.
with com as ( select ss.store_id, ss.store_name, total_refund
from stores ss
left join (
	select s.store_id, coalesce(sum(refund_amount), 0) as total_refund
    from sales s
    left join (
		select ret.sale_id, ref.refund_amount 
        from returns ret 
        inner join refunds ref
        on ret.return_id = ref.return_id
    ) s1
    on s.sale_id = s1.sale_id
    group by s.store_id
) c1 
on ss.store_id = c1.store_id )
select store_id, store_name, total_refund
from com 
where total_refund > (select avg(total_refund) from com);

-- 9. Compare each store's total refund amount with other stores in the same region using ANY and ALL.
with com as ( select ss.store_id, ss.store_name,ss.region, total_refund
from stores ss
left join (
	select s.store_id, coalesce(sum(refund_amount), 0) as total_refund
    from sales s
    left join (
		select ret.sale_id, ref.refund_amount 
        from returns ret 
        inner join refunds ref
        on ret.return_id = ref.return_id
    ) s1
    on s.sale_id = s1.sale_id
    group by s.store_id
) c1 
on ss.store_id = c1.store_id )
select store_id, store_name,region, total_refund
from com c1
where total_refund > any (
select total_refund
from com c2
where c1.region = c2.region and c1.total_refund > c2.total_refund
);

-- 10. Find products whose total return quantity is greater than the average return quantity across all products using a nested subquery.

with temp as (select p.product_id, p.product_name, coalesce(tot, 0) as tt
	from products p
	left join (
		select s.product_id, coalesce(sum(ret.return_quantity), 0) as tot
        from sales s
        inner join returns ret
        on ret.sale_id = s.sale_id
        group by s.product_id
	) p1
    on p.product_id = p1.product_id
)
select product_id, product_name, tt
from temp 
where tt > (select avg(tt) from temp);














