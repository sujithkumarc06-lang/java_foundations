
-- Set 2 – Insurance Policy Reporting


-- Business Scenario:
-- An insurer's policy-administration team requires reports
-- from policies, customers, premiums and claims tables.

-- Tasks:
-- 1. Policies expiring in the next 30 days.
-- 2. Premium per product.
-- 3. Customers with more than one active policy.
-- 4. Claim ratio per product.
-- 5. Policies without claims.
-- 6. Average premium by age band.
-- 7. Monthly new policies.
-- 8. Top-5 agents by premium.
--
-- Use DATE_ADD, DATEDIFF, CASE, CONCAT and SUBSTRING
-- to build age bands and masked policy numbers.
--
-- Use GROUP BY with HAVING to find products whose
-- claim ratio is above 60 percent.
--
-- Use INNER, LEFT and CROSS joins appropriately and
-- explain the choice for each query.
--
-- Document the expected output for each query.
--
-- Deliverables:
-- 1. reports.sql
-- 2. Expected-result document.

CREATE DATABASE insurance_db;

USE insurance_db;

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(50),
    dob DATE
);

CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(50)
);

CREATE TABLE agents (
    agent_id INT PRIMARY KEY,
    agent_name VARCHAR(50)
);

CREATE TABLE policies (
    policy_id INT PRIMARY KEY,
    customer_id INT,
    product_id INT,
    agent_id INT,
    premium_amount DECIMAL(10,2),
    start_date DATE,
    expiry_date DATE,
    status VARCHAR(20),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    FOREIGN KEY (agent_id) REFERENCES agents(agent_id)
);

CREATE TABLE claims (
    claim_id INT PRIMARY KEY,
    policy_id INT,
    claim_amount DECIMAL(10,2),
    FOREIGN KEY (policy_id) REFERENCES policies(policy_id)
);

INSERT INTO customers VALUES
(1, 'Arun', '1995-04-12'),
(2, 'Priya', '1988-07-20'),
(3, 'Rahul', '1978-02-15'),
(4, 'Sneha', '2001-11-05'),
(5, 'Vijay', '1960-09-18'),
(6, 'Anjali', '1992-06-25');

INSERT INTO products VALUES
(101, 'Life Insurance'),
(102, 'Health Insurance'),
(103, 'Vehicle Insurance'),
(104, 'Travel Insurance'),
(105, 'Home Insurance');

INSERT INTO agents VALUES
(201, 'Amit'),
(202, 'Neha'),
(203, 'Ravi'),
(204, 'Divya'),
(205, 'Kiran');

INSERT INTO policies VALUES
(1001, 1, 101, 201, 1500, DATE_SUB(CURDATE(), INTERVAL 2 MONTH), DATE_ADD(CURDATE(), INTERVAL 10 DAY), 'Active'),
(1002, 1, 102, 202, 2000, DATE_SUB(CURDATE(), INTERVAL 5 MONTH), DATE_ADD(CURDATE(), INTERVAL 20 DAY), 'Active'),
(1003, 2, 101, 201, 1800, DATE_SUB(CURDATE(), INTERVAL 3 MONTH), DATE_ADD(CURDATE(), INTERVAL 60 DAY), 'Active'),
(1004, 3, 103, 203, 1200, DATE_SUB(CURDATE(), INTERVAL 4 MONTH), DATE_ADD(CURDATE(), INTERVAL 15 DAY), 'Active'),
(1005, 4, 102, 202, 2500, DATE_SUB(CURDATE(), INTERVAL 6 MONTH), DATE_ADD(CURDATE(), INTERVAL 90 DAY), 'Active'),
(1006, 5, 104, 204, 1600, DATE_SUB(CURDATE(), INTERVAL 7 MONTH), DATE_SUB(CURDATE(), INTERVAL 5 DAY), 'Expired'),
(1007, 6, 105, 205, 1400, DATE_SUB(CURDATE(), INTERVAL 9 MONTH), DATE_ADD(CURDATE(), INTERVAL 25 DAY), 'Active');

INSERT INTO claims VALUES
(501, 1001, 1200),
(502, 1002, 1500),
(503, 1003, 900),
(504, 1004, 800),
(505, 1005, 1000),
(506, 1006, 700);


show tables;
select * from agents;
select * from claims;
select * from customers;
select * from policies;
select * from products;

-- 1. Policies expiring in the next 30 days


select * from policies
where expiry_date between curdate() and date_add(curdate(), interval 30 day);

-- 2. Premium per product

select p.product_id,pro.product_name, sum(p.premium_amount) as total
from policies p
inner join products pro
on pro.product_id = p.product_id
group by product_id;

-- 3. Customers with more than one active policy

select cus.customer_id, cus.customer_name, count(*) as active_policies
from policies p
inner join customers cus
on cus.customer_id = p.customer_id
where status = 'active'
group by cus.customer_id
having count(*) > 1;

-- 4. Claim ratio per product (above 60%)

select p.product_id, p.product_name,
		round(
        (sum(ifnull(claim_amount, 0)) / nullif(sum(premium_amount), 0)) * 100, 2
        ) as claim_ratio
from policies po
inner join products p
on p.product_id = po.product_id
left join
claims c
on c.policy_id = po.policy_id
group by po.product_id
having claim_ratio > 60;

-- 5. Policies without claims

select po.* , c.*
from policies po
left join claims c
on c.policy_id = po.policy_id
where claim_id is null;

-- 6. Average premium by age band

select 
	case
    when timestampdiff(year, c.dob, curdate()) < 18 then 'below 18'
    when timestampdiff(year, c.dob, curdate())  <= 30  then '18 - 30' 
    when timestampdiff(year, c.dob, curdate())  <= 45 then '31 - 45' 
    when timestampdiff(year, c.dob, curdate())  <= 60 then '46 - 60' 
    else 'above 60'
    end as age_group,
    avg(premium_amount)
from customers c
inner join policies p
on c.customer_id = p.customer_id
group by age_group;


-- 7. Monthly new policies

select 
date_format(start_date, '%M - %Y') as Month,
count(*) as new_policies
from policies
group by Month
order by Month;


-- 8. Top 5 agents by premium

select 
a.agent_id, a.agent_name, 
sum(p.premium_amount) as total_premium
from agents a
inner join policies p
on p.agent_id = a.agent_id
group by a.agent_id
order by total_premium desc
limit 5;

-- Masked policy numbers

select 
concat('****', substring(cast(policy_id as char),-4)) as masked
from policies;