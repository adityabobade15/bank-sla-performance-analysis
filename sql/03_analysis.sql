-- 03_analysis.sql
-- Analysis queries behind findings.md. Run after 02_clean.sql.
-- Definitions: a case BREACHES when total_days > sla_days.
--              a case is "on the limit" when total_days = sla_days AND sla_days > 1
--              (cases with SLA 0 or 1 are excluded: the shortest recorded time is 1 working day,
--               so they cannot close any other way).
-- total_days and sla_days are used exactly as recorded (they appear to be working days).

USE sla_project;

-- Q1. Headline KPIs (expected: 71,080 | 70,839 met | 99.66% | 241 breaches | 4,191 on the limit)
SELECT COUNT(*) AS total,
  SUM(total_days <= sla_days) AS met,
  ROUND(100*SUM(total_days <= sla_days)/COUNT(*),2) AS compliance_pct,
  SUM(total_days > sla_days) AS breaches,
  SUM(total_days = sla_days AND sla_days > 1) AS real_on_limit
FROM complaints_clean;

-- Q2. What the records are
SELECT service_type, COUNT(*) AS n FROM complaints_clean GROUP BY service_type ORDER BY n DESC;
SELECT priority, COUNT(*) AS n FROM complaints_clean GROUP BY priority ORDER BY n DESC;
SELECT source, COUNT(*) AS n FROM complaints_clean GROUP BY source ORDER BY n DESC;

-- Q3. By SLA level: breaches and on-limit counts
SELECT sla_days, COUNT(*) AS cases, MIN(total_days) AS min_days, MAX(total_days) AS max_days,
  SUM(total_days > sla_days) AS breaches, SUM(total_days = sla_days) AS on_limit
FROM complaints_clean GROUP BY sla_days ORDER BY sla_days;

-- Q4. Where do breaches sit? Top categories
SELECT category, COUNT(*) AS cases,
  SUM(total_days > sla_days) AS breaches,
  SUM(total_days = sla_days AND sla_days > 1) AS on_limit,
  ROUND(AVG(total_days),1) AS avg_days, ROUND(AVG(sla_days),1) AS avg_sla
FROM complaints_clean GROUP BY category
ORDER BY breaches DESC, on_limit DESC LIMIT 10;

-- Q5. Each category-and-SLA policy with 100+ cases: unused headroom and breaches
SELECT category, sla_days, COUNT(*) AS cases, ROUND(AVG(total_days),1) AS avg_days,
  MAX(total_days) AS max_days,
  ROUND(100*SUM(total_days <= sla_days/2)/COUNT(*),1) AS pct_in_half_sla,
  SUM(total_days > sla_days) AS breaches, SUM(total_days = sla_days) AS on_limit
FROM complaints_clean
GROUP BY category, sla_days
HAVING COUNT(*) >= 100 AND sla_days > 1
ORDER BY cases DESC;

-- Q6. Is the 7-day pattern in "Gagal Retain" a fixed rule? (23,300 of 23,345 close in exactly 7)
SELECT total_days, COUNT(*) AS cases FROM complaints_clean
WHERE category = 'Gagal Retain - Usage Too Low' GROUP BY total_days ORDER BY total_days;

-- Q7. Does priority explain differing SLA targets, or speed?
SELECT category, priority, sla_days, COUNT(*) AS cases FROM complaints_clean
WHERE category IN ('Gagal Retain - Usage Too Low','SmartSpending Off Us','Req Dummy Payment')
GROUP BY category, priority, sla_days ORDER BY category, priority, sla_days;

SELECT category, priority, COUNT(*) AS cases, ROUND(AVG(total_days),2) AS avg_days,
  SUM(total_days > sla_days) AS breaches
FROM complaints_clean
WHERE category IN ('Gagal Retain - Usage Too Low','Req Dummy Payment',
                   'SmartSpending Off Us','Waiving AF - Non Ancam CLS')
GROUP BY category, priority ORDER BY category, priority;

-- Q8. Which categories hold the SLA-7 breaches?
SELECT category, COUNT(*) AS cases, SUM(total_days > sla_days) AS breaches
FROM complaints_clean WHERE sla_days = 7 GROUP BY category ORDER BY cases DESC;

-- Q9. The stretched category by month
SELECT DATE_FORMAT(created_date,'%Y-%m') AS month, COUNT(*) AS cases,
  ROUND(AVG(total_days),2) AS avg_days, SUM(total_days > sla_days) AS breaches,
  SUM(total_days = sla_days) AS on_limit
FROM complaints_clean WHERE category = 'Waiving AF - Non Ancam CLS'
GROUP BY 1 ORDER BY 1;

-- Q10. Shape of resolution time in that category
SELECT total_days, COUNT(*) AS cases FROM complaints_clean
WHERE category = 'Waiving AF - Non Ancam CLS' GROUP BY total_days ORDER BY total_days;

-- Q11. All categories by month: did the June-to-July change hit everything or one workflow?
SELECT DATE_FORMAT(created_date,'%Y-%m') AS month, COUNT(*) AS cases,
  ROUND(AVG(total_days),2) AS avg_days, SUM(total_days > sla_days) AS breaches,
  SUM(total_days = sla_days AND sla_days > 1) AS on_limit,
  SUM(category = 'Waiving AF - Non Ancam CLS') AS non_ancam,
  SUM(category = 'Waiving AF - Ancam CLS') AS ancam
FROM complaints_clean GROUP BY 1 ORDER BY 1;

-- Q12. Weekly volume vs breaches for the stretched category (volume alone does not explain breaches)
SELECT YEARWEEK(created_date,3) AS yr_week, MIN(created_date) AS week_start,
  COUNT(*) AS cases, SUM(total_days > sla_days) AS breaches,
  ROUND(AVG(total_days),2) AS avg_days
FROM complaints_clean WHERE category = 'Waiving AF - Non Ancam CLS'
GROUP BY 1 ORDER BY 1;

-- Q13. Creation dates with the most breaches, all categories (top 2 hold 128 of 241)
SELECT created_date, COUNT(*) AS cases, SUM(total_days > sla_days) AS breaches
FROM complaints_clean GROUP BY created_date ORDER BY breaches DESC LIMIT 5;

-- Q14. What happened to cases created on the two worst dates? (they closed in batches)
SELECT created_date, closed_date, COUNT(*) AS cases, MAX(total_days) AS max_days,
  SUM(total_days > sla_days) AS breaches
FROM complaints_clean
WHERE category = 'Waiving AF - Non Ancam CLS'
  AND created_date IN ('2023-03-17','2023-05-02')
GROUP BY created_date, closed_date ORDER BY created_date, closed_date;

-- Q15. How late are the 241 breaches? (183 one day late, 27 two, 25 three, 5 four, 1 seven)
SELECT total_days - sla_days AS days_late, COUNT(*) AS cases
FROM complaints_clean WHERE total_days > sla_days GROUP BY 1 ORDER BY 1;
