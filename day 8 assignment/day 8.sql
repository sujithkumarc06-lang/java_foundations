# Set 2 – Airline Seat Booking

/*
Business Scenario

An airline's booking service must reserve a seat and record the booking atomically, even when two customers select the same seat.

Tasks

1. Write the booking transaction: check the seat with SELECT ... FOR UPDATE, insert the booking and update the seat status.
2. Simulate two simultaneous bookings for the same seat from two sessions and explain the locking behaviour.
3. Produce a ranked report of passengers by fare per flight using RANK and DENSE_RANK and explain the difference with tied fares.
4. Rewrite the report as a CTE and add a running total of revenue per flight using SUM() OVER (PARTITION BY ... ORDER BY ...).
5. Use a correlated subquery to list passengers whose fare is above the average fare of their flight.

Deliverables:
booking_transaction.sql, ranking_report.sql and a note on the observed locking.
*/

-- DATABASE AND TABLE CREATION

CREATE DATABASE airline_db;

USE airline_db;

CREATE TABLE flights (
    flight_id INT PRIMARY KEY,
    flight_name VARCHAR(50)
) ENGINE = InnoDB;

CREATE TABLE passengers (
    passenger_id INT PRIMARY KEY,
    passenger_name VARCHAR(50)
) ENGINE = InnoDB;

CREATE TABLE seats (
    seat_id INT PRIMARY KEY,
    flight_id INT,
    seat_number VARCHAR(10),
    status VARCHAR(20) DEFAULT 'Available',
    FOREIGN KEY (flight_id) REFERENCES flights(flight_id)
) ENGINE = InnoDB;

CREATE TABLE bookings (
    booking_id INT PRIMARY KEY,
    passenger_id INT,
    flight_id INT,
    seat_id INT,
    fare DECIMAL(10,2),
    booking_date DATE,
    FOREIGN KEY (passenger_id) REFERENCES passengers(passenger_id),
    FOREIGN KEY (flight_id) REFERENCES flights(flight_id),
    FOREIGN KEY (seat_id) REFERENCES seats(seat_id),
    UNIQUE (seat_id)
) ENGINE = InnoDB;

-- INSERT SAMPLE DATA

INSERT INTO flights VALUES
(1, 'Chennai Express'),
(2, 'Delhi Express');

INSERT INTO passengers VALUES
(101, 'Arun'),
(102, 'Bala'),
(103, 'Charan'),
(104, 'Deepak'),
(105, 'Ezhil');

INSERT INTO seats VALUES
(1, 1, '10A', 'Available'),
(2, 1, '10B', 'Available'),
(3, 1, '10C', 'Available'),
(4, 2, '11A', 'Available'),
(5, 2, '11B', 'Available');

INSERT INTO bookings VALUES
(1, 101, 1, 1, 5000, '2026-12-01'),
(2, 102, 1, 2, 6000, '2026-12-02'),
(3, 103, 1, 3, 6000, '2026-12-03'),
(4, 104, 2, 4, 7000, '2026-12-04'),
(5, 105, 2, 5, 5000, '2026-12-05');

show tables;
select * from bookings;
select * from flights;
select * from passengers;
select * from seats;

-- TASK 1: Write a booking transaction using SELECT ... FOR UPDATE, insert the booking and update the seat status. Validate seat availability.
start transaction;
select status 
from seats
where seat_id = 1 and flight_id = 1
for update;
update seats 
set status = 'Booked'
where seat_id = 1 and flight_id = 1;
commit;

-- TASK 2: Simulate two simultaneous bookings for the same seat using two database sessions and demonstrate the locking behaviour.
start transaction;
select status 
from seats
where seat_id = 2 and flight_id = 1
for update;
commit;

-- in session 2
USE airline_db;

start transaction;

select status 
from seats
where seat_id = 2 and flight_id = 1
for update;

commit;

-- TASK 3: Rank passengers by fare per flight using RANK() and DENSE_RANK(). Show the difference when fares are tied.
select p.passenger_id, p.passenger_name,b.flight_id,
	fare,
    RANK() over(
    partition by b.flight_id
    order by fare
    ) as ranking
from passengers p
left join bookings b
on p.passenger_id = b.passenger_id;

select p.passenger_id, p.passenger_name,b.flight_id,
	fare,
    DENSE_RANK() over(
    partition by b.flight_id
    order by fare
    ) as ranking
from passengers p
left join bookings b
on p.passenger_id = b.passenger_id;

-- TASK 4: Rewrite the ranking report using a CTE and calculate the running total of revenue per flight using SUM() OVER 
-- (PARTITION BY flight_id ORDER BY fare).

with report as (
select flight_id, fare , sum(fare) over(PARTITION BY flight_id ORDER BY fare rows between unbounded preceding and current row) as tot
, rank() over(PARTITION BY flight_id ORDER BY fare)
from bookings
)
select * 
from report;

-- TASK 5: Use a correlated subquery to list passengers whose fare is above the average fare of their respective flights.
select p.passenger_id, p.passenger_name, b.fare
from passengers p
inner join bookings b
on p.passenger_id = b.passenger_id
where b.fare > (
select avg(fare)
from bookings bb
where bb.flight_id = b.flight_id
);




