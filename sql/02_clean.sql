-- 02_clean.sql
-- Builds complaints_clean: typed dates and integers, trimmed text, safe handling of bad values.
-- Run after 01_load_and_audit.sql.

USE sla_project;

DROP TABLE IF EXISTS complaints_clean;

CREATE TABLE complaints_clean AS
SELECT
  -- arbitrary row number (the raw table has no key): do not cite specific IDs
  ROW_NUMBER() OVER () AS complaint_id,
  CASE WHEN CreatedTime REGEXP '^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$'
       THEN STR_TO_DATE(CreatedTime,'%e/%m/%Y') END AS created_date,
  CASE WHEN ClosedTime REGEXP '^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$'
       THEN STR_TO_DATE(ClosedTime,'%e/%m/%Y') END AS closed_date,
  CASE WHEN TglBukaRek REGEXP '^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$'
       THEN STR_TO_DATE(TglBukaRek,'%e/%m/%Y') END AS account_open_date,
  TRIM(SourceName) AS source,
  TRIM(PriorityName) AS priority,
  TRIM(ServiceName) AS service_type,
  TRIM(CategoryName) AS category,
  TRIM(ChannelName) AS channel_name,
  CAST(SLA AS UNSIGNED) AS sla_days,
  CAST(TotalDay AS UNSIGNED) AS total_days,
  CASE WHEN Nominal REGEXP '^[0-9]+([.][0-9]+)?$' THEN CAST(Nominal AS DECIMAL(18,2)) END AS amount,
  NULLIF(TRIM(GenderName),'NULL') AS gender,
  CASE WHEN DOB REGEXP '^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$'
       THEN YEAR(STR_TO_DATE(DOB,'%e/%m/%Y')) END AS birth_year,
  TRIM(NamaProduk) AS product_name,
  TRIM(JenisProdukName) AS product_type
FROM complaints_raw;

-- ---------------------------------------------------------------------------
-- CHECKS
-- ---------------------------------------------------------------------------

-- C1. Integrity
-- expected: 71,080 rows; bad_* = 0; closed_before_created = 0;
--           has_open_date = 5,500; has_amount = 7,674; no_birth_year = 27
SELECT COUNT(*) AS rows_clean,
  SUM(created_date IS NULL) AS bad_created,
  SUM(closed_date IS NULL) AS bad_closed,
  SUM(sla_days IS NULL) AS bad_sla,
  SUM(total_days IS NULL) AS bad_total,
  SUM(closed_date < created_date) AS closed_before_created,
  SUM(account_open_date IS NOT NULL) AS has_open_date,
  SUM(amount IS NOT NULL) AS has_amount,
  SUM(birth_year IS NULL) AS no_birth_year
FROM complaints_clean;

-- C2. Stray spaces in the raw data ("before" numbers)
-- expected: source 0, priority 0, category 74, channel_name 260
SELECT SUM(CHAR_LENGTH(SourceName)<>CHAR_LENGTH(TRIM(SourceName))) AS source_untrimmed,
  SUM(CHAR_LENGTH(PriorityName)<>CHAR_LENGTH(TRIM(PriorityName))) AS priority_untrimmed,
  SUM(CHAR_LENGTH(CategoryName)<>CHAR_LENGTH(TRIM(CategoryName))) AS category_untrimmed,
  SUM(CHAR_LENGTH(ChannelName)<>CHAR_LENGTH(TRIM(ChannelName))) AS channel_untrimmed
FROM complaints_raw;

-- C3. Did trimming merge any categories? (expected: 69 and 69, so nothing merged)
SELECT COUNT(DISTINCT CategoryName) AS raw_categories,
       COUNT(DISTINCT TRIM(CategoryName)) AS clean_categories
FROM complaints_raw;

-- C4. Completeness of optional fields (expected: product_type empty 37,059; product_name empty 65,580)
SELECT COUNT(*) AS total,
  SUM(product_type IS NULL OR product_type IN ('','NULL')) AS no_type,
  SUM(product_name IS NULL OR product_name IN ('','NULL')) AS no_name
FROM complaints_clean;

-- Export for Power BI:
--   Right-click complaints_clean > Table Data Export Wizard > CSV.
--   The wizard writes NULL numbers as 0 (amount, birth_year), so those columns, plus
--   account_open_date, gender, product_name and product_type, are removed in Power Query.
