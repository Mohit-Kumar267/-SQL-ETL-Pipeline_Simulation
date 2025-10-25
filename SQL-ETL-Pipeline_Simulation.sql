-- Step 1: Create Staging Table
create database csv;
use csv;
DROP TABLE IF EXISTS stg_sales;

CREATE TABLE stg_sales (
    sale_id INTEGER,
    customer_name TEXT,
    amount REAL,
    sale_date TEXT
);
-- Step 2: Create a Cleaned View or Temporary Table
DROP TABLE IF EXISTS stg_sales_cleaned;

CREATE TABLE stg_sales_cleaned AS
SELECT DISTINCT
    sale_id,
    TRIM(customer_name) AS customer_name,
    amount,
    sale_date
FROM stg_sales
WHERE amount IS NOT NULL;

-- Step 3: Create Production Table
DROP TABLE IF EXISTS sales;

CREATE TABLE sales (
    sale_id INTEGER PRIMARY KEY,
    customer_name TEXT NOT NULL,
    amount REAL NOT NULL,
    sale_date TEXT NOT NULL,
    load_timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Insert transformed data into production
INSERT INTO sales (sale_id, customer_name, amount, sale_date)
SELECT sale_id, customer_name, amount, sale_date
FROM stg_sales_cleaned;

-- Step 4: Create ETL Audit Table
DROP TABLE IF EXISTS etl_audit_log;

CREATE TABLE etl_audit_log (
    audit_id INTEGER PRIMARY KEY AUTO_INCREMENT,
    process_name TEXT,
    records_inserted INTEGER,
    run_timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Log the ETL run
INSERT INTO etl_audit_log (process_name, records_inserted)
SELECT 'Sales_ETL_Load', COUNT(*) FROM sales;

-- Step 5: Trigger to cleanup staging tables after ETL insert
DROP TRIGGER IF EXISTS trg_cleanup_staging;

SET SQL_SAFE_UPDATES = 0;
DELIMITER $$

CREATE TRIGGER trg_cleanup_staging
AFTER INSERT ON etl_audit_log
FOR EACH ROW
BEGIN
    IF NEW.process_name = 'Sales_ETL_Load' THEN
        DELETE FROM stg_sales;
        DELETE FROM stg_sales_cleaned;
    END IF;
END$$

CREATE TABLE IF NOT EXISTS etl_metadata (
    table_name TEXT,
    description TEXT
);

INSERT INTO etl_metadata VALUES
('stg_sales', 'Raw imported sales data'),
('stg_sales_cleaned', 'Cleaned and deduplicated sales data'),
('sales', 'Final production sales table'),
('etl_audit_log', 'Tracks ETL job runs and inserted record counts');







