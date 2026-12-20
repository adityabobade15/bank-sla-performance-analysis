# Banking Service Request SLA Performance Analysis

Do bank service requests meet their SLAs, and where do the misses come from?
This project cleans 71,080 anonymized requests from 2023 in MySQL, analyzes SLA compliance, and presents the results in a 2-page Power BI dashboard.

## Key results

- **99.66% SLA compliance** (241 breaches in 71,080 requests); **76% of breaches missed the deadline by one working day.**
- **Two creation dates hold 53% of all breaches** (2023-03-17 and 2023-05-02); the cases were closed in batches, one day late.
- **One workflow, "Waiving AF - Non Ancam CLS", holds 63% of breaches** from 21% of volume.
- **Some SLA targets have large unused headroom** (for example "Req Dummy Payment": SLA 8 days, average 1.0, maximum 3, and no breaches), which is a candidate for review.

Full write-up with recommendations, limits and a data-quality log: [findings.md](findings.md)

## Dashboard

![Overview page](screenshots/overview.png)
![Where breaches sit page](screenshots/where-breaches-sit.png)

File: `dashboard/SLA_Performance_Dashboard.pbix` (built in Power BI Desktop from a CSV export of `complaints_clean`).

## Data

- **Source:** "Dataset for SLA Duration Prediction in Customer Complaint Handling", Zenodo, https://zenodo.org/records/18181797 (published 28 November 2025), licensed **CC BY 4.0**.
- 71,080 closed requests from one bank, created in 2023. Not included in this repository; download `ComplainData.csv` from Zenodo.
- Durations are used as recorded and appear to be working days.

## Method

1. `sql/01_load_and_audit.sql`: load the CSV into MySQL as text and audit it (missing values, malformed dates, stray spaces).
2. `sql/02_clean.sql`: build `complaints_clean` with typed dates and integers, trimmed text and safe handling of bad values.
3. `sql/03_analysis.sql`: compliance, near-misses, breach concentration, batch closing, SLA headroom.
4. Power BI: KPI cards, breaches by month and lateness, category table, top breach dates.

Definitions: a request **breaches** when `total_days > sla_days`. It is **on the limit** when `total_days = sla_days` and `sla_days > 1` (SLA 0 and 1 are excluded because the shortest recorded time is one working day).

## How to reproduce

1. Install MySQL 8 and download `ComplainData.csv` from the Zenodo link above.
2. Open `sql/01_load_and_audit.sql` and set the file path in the `LOAD DATA LOCAL INFILE` line.
3. Start the command-line client with local loading enabled: `mysql --local-infile=1 -u root -p`, then run the three SQL files in order. (The MySQL Workbench import wizard guessed wrong column types and was not used.)
4. Check the expected numbers written in the comments of each file (for example 71,080 rows and 99.66% compliance).

## Limitations

- One bank and one year; no staffing, workload or cause data, so the analysis shows where and when breaches occurred, not why.
- Only closed requests are in the data, so open backlog is invisible.
- Several fields are mostly empty and were not used (account-open date, product name, product type, amount).
- Some categories are very small, so their breach rates are flags, not conclusions.

## Tools

MySQL 8, Power BI Desktop (DAX measures and calculated columns).

## Credit

Dataset: see the Zenodo record above (CC BY 4.0). Analysis by Aditya Bobade.
