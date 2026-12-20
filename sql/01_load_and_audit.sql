-- 01_load_and_audit.sql
-- Banking Service Request SLA Performance Analysis
-- Loads the raw CSV into MySQL and audits it. Run this file first.
--
-- Before you run it
--   1. Download ComplainData.csv from https://zenodo.org/records/18181797 (CC BY 4.0).
--   2. Use the MySQL command-line client so LOAD DATA LOCAL INFILE is allowed:
--          mysql --local-infile=1 -u root -p
--      If needed, also run: SET GLOBAL local_infile = 1;
--      (The Workbench import wizard guessed wrong column types, so it was not used.)
--   3. Replace the file path in step 2 with the location of your copy (use forward slashes).

DROP DATABASE IF EXISTS sla_project;
CREATE DATABASE sla_project;
USE sla_project;

-- 1. Raw table: every column is TEXT so nothing is altered at load time
CREATE TABLE complaints_raw (
  TglBukaRek TEXT, CreatedTime TEXT, ClosedTime TEXT, SourceName TEXT,
  PriorityName TEXT, Nominal TEXT, DOB TEXT, ServiceName TEXT,
  CategoryName TEXT, ChannelName TEXT, SLA TEXT, TotalDay TEXT,
  GenderName TEXT, NamaProduk TEXT, JenisProdukName TEXT
);

-- 2. Load the CSV (expected result: 71,080 rows affected, 0 warnings)
LOAD DATA LOCAL INFILE 'C:/path/to/ComplainData.csv'
INTO TABLE complaints_raw
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES;

-- ---------------------------------------------------------------------------
-- AUDIT
-- ---------------------------------------------------------------------------

-- A1. First rows: should be real data, not a repeated header
SELECT * FROM complaints_raw LIMIT 5;

-- A2. Size and date range (expected: 71,080 rows, 2023-01-01 to 2023-12-31)
SELECT COUNT(*) AS total_rows,
       MIN(STR_TO_DATE(CreatedTime,'%e/%m/%Y')) AS first_date,
       MAX(STR_TO_DATE(CreatedTime,'%e/%m/%Y')) AS last_date,
       COUNT(DISTINCT CategoryName) AS categories
FROM complaints_raw;

-- A3. Missing or placeholder values
-- (only TglBukaRek, the account-open date, is largely missing: 65,580 rows)
SELECT SUM(TotalDay='NULL' OR TotalDay IS NULL OR TotalDay='') AS no_totalday,
       SUM(SLA='NULL' OR SLA IS NULL OR SLA='') AS no_sla,
       SUM(ClosedTime='NULL' OR ClosedTime IS NULL OR ClosedTime='') AS no_closed,
       SUM(TglBukaRek='NULL' OR TglBukaRek IS NULL OR TglBukaRek='') AS no_open_date
FROM complaints_raw;

-- A4. Category-like columns; brackets reveal stray spaces (e.g. '[CRM ]')
SELECT 'source' AS col, CONCAT('[',SourceName,']') AS val, COUNT(*) AS n FROM complaints_raw GROUP BY SourceName
UNION ALL SELECT 'priority', CONCAT('[',PriorityName,']'), COUNT(*) FROM complaints_raw GROUP BY PriorityName
UNION ALL SELECT 'service', CONCAT('[',ServiceName,']'), COUNT(*) FROM complaints_raw GROUP BY ServiceName
UNION ALL SELECT 'channel', CONCAT('[',ChannelName,']'), COUNT(*) FROM complaints_raw GROUP BY ChannelName
UNION ALL SELECT 'gender', CONCAT('[',GenderName,']'), COUNT(*) FROM complaints_raw GROUP BY GenderName
ORDER BY 1, 3 DESC;

-- A5. Date values that do not match d/mm/yyyy
-- (only DOB has any: 27 rows containing the value '01LL')
SELECT 'created' AS col, CreatedTime AS val, COUNT(*) AS n FROM complaints_raw
  WHERE CreatedTime NOT REGEXP '^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$' GROUP BY CreatedTime
UNION ALL SELECT 'closed', ClosedTime, COUNT(*) FROM complaints_raw
  WHERE ClosedTime NOT REGEXP '^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$' GROUP BY ClosedTime
UNION ALL SELECT 'open_date', TglBukaRek, COUNT(*) FROM complaints_raw
  WHERE TglBukaRek <> 'NULL' AND TglBukaRek NOT REGEXP '^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$' GROUP BY TglBukaRek
UNION ALL SELECT 'dob', DOB, COUNT(*) FROM complaints_raw
  WHERE DOB NOT REGEXP '^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$' GROUP BY DOB
ORDER BY 1, 3 DESC LIMIT 30;

-- A6. Spread of recorded resolution time (TotalDay appears to be working days)
SELECT TotalDay, COUNT(*) AS cases FROM complaints_raw GROUP BY TotalDay ORDER BY 2 DESC LIMIT 15;
