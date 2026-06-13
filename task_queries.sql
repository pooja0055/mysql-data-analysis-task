USE employees;
SHOW TABLES;
SELECT COUNT(*) FROM departments;   -- Expected: 9
SELECT COUNT(*) FROM employees;     -- Expected: 300024
SELECT COUNT(*) FROM titles;        -- Expected: 443308
SELECT COUNT(*) FROM salaries;      -- Expected: 2844047

DESCRIBE employees;

DESCRIBE salaries;

SELECT e.first_name, e.hire_date, s.salary
FROM employees e
JOIN salaries s ON e.emp_no = s.emp_no
WHERE e.hire_date >= '2023-01-01'
AND s.salary > 50000;

-- Verify task mastery

SELECT
  COUNT(*) AS total_filtered,
  MIN(s.salary) AS min_salary,
  MAX(e.hire_date)AS latest_hire
FROM employees e
JOIN salaries s ON e.emp_no = s.emp_no
JOIN dept_emp  de  ON e.emp_no = de.emp_no
JOIN departments d ON de.dept_no = d.dept_no
WHERE d.dept_name = 'Sales'
AND e.hire_date BETWEEN '1990-01-01' AND '1999-12-31'
AND e.last_name LIKE 'S%';






-- Department Salary Summary

SELECT 
d.dept_name AS Department,
COUNT(DISTINCT e.emp_no) AS Employees,
ROUND(AVG(s.salary), 2) AS Avg_Salary,
FORMAT(MIN(s.salary), 0) AS Min_Salary,
FORMAT(MAX(s.salary), 0) AS Max_salary,
FORMAT(MAX(s.salary) - MIN(s.salary), 0) AS Salary_Range
FROM departments d
JOIN dept_emp de ON d.dept_no = de.dept_no
JOIN employees e ON de.emp_no = e.emp_no
JOIN salaries s ON e.emp_no = s.emp_no
WHERE de.to_date > CURDATE()
AND s.to_date > CURDATE()
GROUP BY d.dept_name
ORDER BY Avg_Salary DESC; 



-- Yearly Hiring Trends

SELECT 
YEAR(hire_date) AS Hire_Year,
COUNT(*) AS New_Hires,
COUNT(*) - LAG(COUNT(*)) OVER (ORDER BY YEAR(hire_date)) AS YoY_Change,
CONCAT(ROUND(100 * (COUNT(*) - LAG(COUNT(*)) OVER()) / LAG(COUNT(*)) OVER (),
1), '%') AS Growth_Rate
FROM employees
GROUP BY Hire_Year
HAVING Hire_Year BETWEEN 1985 AND 1995
ORDER By Hire_Year;


-- High-Earning Departments(HAVING)

SELECT 
d.dept_name,
ROUND(AVG(s.salary)) AS avg_salary,
COUNT(*) AS employees
FROM departments d
JOIN dept_emp de ON d.dept_no = de.dept_no
JOIN salaries s ON de.emp_no = s.emp_no
WHERE s.to_date > CURDATE()
GROUP BY d.dept_name
HAVING AVG(s.salary) > 70000
AND COUNT(*) > 10000;



-- Salary Distribution Report

SELECT
d.dept_name,
FLOOR(s.salary/10000)*10000 AS Salary_Bucket,
COUNT(*) AS Employees,
LPAD(CONCAT(ROUND(100*COUNT(*)/SUM(COUNT(*)) OVER (PARTITION BY d.dept_name),
1), '%'), 5, ' ')AS Distribution
FROM departments d
JOIN dept_emp de ON d.dept_no = de.dept_no
JOIN salaries s ON de.emp_no = s.emp_no 
WHERE s.to_date > CURDATE()
AND d.dept_name = 'Sales'
GROUP BY d.dept_name, Salary_Bucket
ORDER BY Salary_Bucket;



-- Verify total current employees
SELECT COUNT(DISTINCT emp_no) FROM salaries WHERE to_date > CURDATE();

-- Check for null departments
SELECT COUNT(*) FROM dept_emp WHERE dept_no IS NULL;


-- Inner Join : Employee-Department Mapping

SELECT
e.emp_no,
CONCAT(e.first_name, ' ', e.last_name) AS name,
d.dept_name
FROM employees e
INNER JOIN dept_emp de ON e.emp_no = de.emp_no
INNER JOIN departments d ON de.dept_no = d.dept_no
WHERE de.to_date > CURDATE()
LIMIT 5;

  
  
  
-- LEFT JOIN : Employees with Manager Info

SELECT
e.emp_no,
CONCAT(e.first_name, '  ', e.last_name) AS employee,
CONCAT(m.first_name, ' ' , m.last_name) AS manager
FROM employees e
LEFT JOIN dept_manager dm ON dm.dept_no = (
SELECt dept_no
FROM dept_emp
WHERE emp_no = e.emp_no
AND to_date > CURDATE()
)
LEFT JOIN employees m ON dm.emp_no = m.emp_no
WHERE dm.to_date > CURDATE()
LIMIT 5 ;



-- UNION : Combine active/ Former Employees

-- Active employees in Sales
SELECT 
emp_no, 
'Active' AS status,
dept_name
FROm dept_emp de
JOIN departments d ON de.dept_no = d.dept_no
WHERE de.to_date > CURDATE()
AND d.dept_name = 'Sales'

UNION ALL

-- Fromer sales employees
SELECT 
emp_no,
'Former' AS status,
dept_name
FROm dept_emp de
JOIN departments d ON de.dept_no = d.dept_no
WHERE de.to_date <= CURDATE()
AND d.dept_name = 'Sales'
LIMIT 5;



-- Correlated Subquery : Current Salary

SELECT 
e.emp_no,
e.first_name,
(SELECT salary 
FROM salaries s
WHERE s.emp_no = e.emp_no
AND s.to_date > CURDATE()
) AS current_salary
FROM employees e
WHERE e.emp_no BETWEEN 10001 AND 10010;


-- Dupliate Handling: Unique Job Titles

-- Problem: Multiple title changes per employee
SELECT emp_no, title
FROM titles
WHERE emp_no = 10001;

-- Solution : Get distinct current titles
SELECT DISTINCT 
t.title AS unique_titles
FROM titles t
WHERE t.to_date > CURDATE();



-- COMPLES Scenario : Department Gender Ratios

SELECT 
d.dept_name, 
ROUND(100 * SUM(IF(e.gender='F', 1, 0)) / COUNT(*),1) AS female_pct,
ROUND(100 * SUM(IF(e.gender='M', 1, 0)) / COUNT(*),1) AS male_pct
FROM departments d 
JOIN dept_emp de ON d.dept_no = de.dept_no
JOIN employees e ON de.emp_no = e.emp_no
WHERE de.to_date > CURDATE()
GROUP By d.dept_name
HAVING COUNT(*) > 1000;


-- JOIN Performance Optimization

-- Add covering index
CREATE INDEX idx_emp ON salaries (emp_no, salary, to_date);

-- Optimized query
EXPLAIN ANALYZE 
SELECT
e.emp_no, 
MAX(s.salary) AS max_salary
FROM employees e
JOIN salaries s ON e.emp_no = s.emp_no
GROUP BY e.emp_no
LIMIT 10;



-- Create practice table
CREATE TABLE employee_sandbox AS
SELECT * FROM employees LIMIT 1000;

-- INSERT : Add NEW Employees
INSERT INTO employee_sandbox
(emp_no, birth_date, first_name, last_name, gender, hire_date)
VALUES
(500001, '1995-14', 'Emma', 'Johnson', 'F', '2023-06-01');

-- Bulk insert
INSERT INTO employee_sandbox VALUES
(500002, '1990-11-03', 'Liam', 'Smith', 'M', '2023-06-01'),
(500003, '1988-04-22', 'Olivia', 'Brown', 'F', '2023-06-01');

-- verify
SELECT * FROM employee_sandbox
WHERE emp_no >= 500000;


-- UPDATE : Modify Existing Records

-- Correct name spelling
SET SQL_SAFE_UPDATES = 0;
UPDATE employee_sandbox
SET first_name = 'Amelia'
WHERE emp_no = 500003;

SET SQL_SAFE_UPDATES = 1;



-- Department tranfer simulation
UPDATE employee_sandbox
SET hire_date = '2023-07-15'
WHERE first_name = 'Georgi'
AND last_name = 'Facello';

-- Verify
SELECT * FROM employee_sandbox
WHERE first_name IN ('Amelia', 'Georgi');


-- DELETE : Remove Records
-- Delete test records
DELETE FROM employee_sandbox
WHERE hire_date = '2023=06-01'
AND emp_no > 500000;

-- Verify deletion
SELECT COUNT(*) FROM employee_sandbox
WHERE emp_no > 500000;


-- Primary Key Violation

-- Attempt duplicate employee number
INSERT INTO employee_sandbox
VALUES
(10001, '1953-09-02', 'John', 'Doe', 'M','1986-06-26');

-- FOREIGN KEY Enforcement

-- Create related tables

CREATE TABLE salary_sandbox AS 
SELECT * FROM salaries
 LIMIT 1000; 
ALTER TABLE salary_sandbox ADD PRIMARY KEY (emp_no, from_date); 

-- Add forign key constraint
ALTER TABLE employee_sandbox
ADD PRIMARY KEY (emp_no);

-- Step 2: Add Foreign Key to child table
ALTER TABLE salary_sandbox
ADD CONSTRAINT fk_emp
FOREIGN KEY (emp_no) REFERENCES employee_sandbox(emp_no);

-- Step 3: Verify employee_sandbox
DESCRIBE employee_sandbox;

-- Step 4: Verify salary_sandbox
DESCRIBE salary_sandbox;


ALTER TABLE salary_sandbox
ADD CONSTRAINT fk_emp
FOREIGN KEY (emp_no) REFERENCES employee_sandbox(emp_no);

-- Attempt invalid insert
INSERT INTO salary_sandbox  
VALUES (999999, 80000, '2023-01-01', '9999-01-01'); 



-- Transaction Control 
-- Atomic Update Example

START TRANSACTION;

-- 1. Update name
SET SQL_SAFE_UPDATES = 0;
UPDATE employee_sandbox
SET first_name = 'Alexander'
WHERE emp_no = 10002;
 
SET SQL_SAFE_UPDATES = 1;

-- 2. Simulate salary update
INSERT INTO salary_sandbox
VALUES (10002, 75000, CURDATE(), '9999-01-01');

-- Verify changes before commit
SELECT * FROM employee_sandbox WHERE emp_no = 10002;
SELECT * FROM salary_sandbox WHERE emp_no = 10002;

-- Undo changes
ROLLBACK;

-- Verify rollback
SELECT * FROM employee_sandbox WHERE emp_no = 10002;


-- Savepoints

START TRANSACTION;

-- Initial update
SET SQL_SAFE_UPDATES = 0;

UPDATE employee_sandbox
SET hire_date = '2023-01-01'
WHERE emp_no = 10003;

SET SQL_SAFE_UPDATES = 1;

SAVEPOINT sp1;

-- Risky operation
DELETE FROM employee_sandbox
WHERE first_name LIKE 'A%';

-- REvert to savepoint
ROLLBACK TO SAVEPOINT sp1;
COMMIT;


-- Consistency Queries

-- Pre-update snapshot
CREATE TABLE pre_update AS
SELECT * FROM employee_sandbox;

-- After modifications
SELECT
(SELECT COUNT(*) FROM pre_update) AS old_count,
(SELECT COUNT(*) FROM employee_sandbox) As new_count,
old_count - new_count AS delta;


-- Constarint Management

-- Adding Constraints
-- Add unique email constairnt
ALTER TABLE employee_sandbox
ADD COLUMN email VARCHAR(255);

ALTER TABLE employee_sandbox
ADD CONSTRAINT uc_email UNIQUE(email);

-- Test violation

SET SQL_SAFE_UPDATEs = 0;
UPDATE employee_sandbox
SET email = 'test@comapany.com'
WHERE emp_no = 10001; 

UPDATE employee_sandbox
SET email = 'test@company.com'
WHERE emp_no = 10002;

SET SQL_SAFE_UPDATES = 1;

-- CONSTARINT Removal
-- REMOVE foreign key temporarily
ALTER TABLE salary_sandbox
DROP FOREIGN KEY fk_emp;


-- Bulk lod historical data

SHOW VARIABLES LIKE 'secure_file_priv';


LOAD DATA INFILE 'legacy_salaries.csv'
INTO TABLE salary_sandbox;

-- Re-enable constraint
ALTER TABLE salary_sandbox
ADD CONSTRAINT fk_emp
FOREIGN KEY (emp_no)
REFERENCES employee_sandbox(emp_no)
ON DELETE CASCADE;


-- REAL WORLD SCENARIOS

-- Scenario1 : Department Consolidation

START TRANSACTION;

-- 1. Move all HR employee to People Ops
SET SQL_SAFE_UPDATES = 0;
UPDATE dept_emp
SET dept_no = (SELECT dept_no FROM departments WHERE  dept_name = 'People Ops')
WHERE dept_no = (SELECT dept-no FROM departments WHERE dept_name = 'Human Resource')
AND to_date > CURDATE(); 

-- 2. Archive old deaprtment
DELETE FROM departments
WHERE dept_name = 'Human Resource';

-- Verify no active employee in HR
SELECT COUNT(*) FROM dept_emp
WHERE dept_no = 'd007'
ANd to_date > CURDATE();


-- Scenario 2 : GDPR Data Purge

-- CREATE deletion log

CREATE TABLE deletion_audit ( 
emp_no INT PRIMARY KEY, 
delete_date DATE 
); 
BEGIN;

-- Record before deletion
INSERT INTO deletion_audit 
SELECT emp_no, CURDATE()  
FROM employee_sandbox  
WHERE hire_date < '1990-01-01'; 

-- Cascade delete
DELETE FROm employee_sandbox
WHERE hire_date < '1990-01-01';

-- Verify
SELECT COUNT(*) FROM employee_sandbox
WHERE hire_date < '1990-01-01';

COMMIT;




  
