# Findings: Banking Service Request SLA Performance, 2023

Data: 71,080 anonymized, closed service requests from one bank, created 2023-01-01 to 2023-12-31.
All figures come from the queries in `sql/03_analysis.sql`. "Days" are working days as recorded in the data
(`TotalDay` and `SLA` appear to count working days; the holiday calendar is unknown).

## Headline

- **99.66% of requests met their SLA** (70,839 of 71,080). **241 breached** (0.34%).
- **Breaches were small.** 183 (76%) missed the deadline by one working day, 27 by two, 25 by three, 5 by four and 1 by seven.
- **4,191 requests (5.9%) closed exactly on the SLA limit.** SLA-0 and SLA-1 cases are excluded from this count because the
  shortest recorded resolution time is one working day, so they cannot close any other way. (Counting them would give 6,319, which overstates near-misses.)

## What the data shows

1. **One workflow holds most of the breaches.** "Waiving AF - Non Ancam CLS" is 21% of all requests (14,927) but 63% of
   breaches (153 of 241), and 3,557 of its cases closed exactly on the limit. Its sibling "Waiving AF - Ancam CLS" has the same
   SLA of 8 days, averages 3.8 days against 6.0, and had no breaches.
2. **Breaches are concentrated in time.** Two creation dates hold 128 of the 241 breaches (53%): 2023-03-17 (84 breaches among
   426 requests created that day) and 2023-05-02 (44 among 477). The top five dates hold 162 (67%).
3. **Those breaches were batches, one day late.** Of the 128, 125 missed the deadline by exactly one working day and 3 by two.
   Cases created on the same day closed together: 136 of the 148 "Non Ancam" cases created on 2023-03-17 closed on just two dates
   (03-31 and 04-03), and all 186 created on 2023-05-02 closed on three dates.
4. **Volume alone does not explain the breaches.** The busiest week for this category had 1,528 cases and 13 breaches; a week
   with 929 cases had none.
5. **The pressure eased after June.** 212 of 241 breaches (88%) were created January to June. In this category, cases closing exactly on the limit fell from 604 in June to 0 in July at
   similar volume, and average resolution time fell from 6.66 to 4.87 days. The data cannot say what changed. Volume in the
   category also faded from 3,761 in May to 21 in October.
6. **Some SLA targets look loose.** These had SLA 5 to 10 days, thousands of cases (6,712 in total), and no breaches:
   "Req Dummy Payment" (SLA 8, average 1.0 day, maximum 3), "BI-FAST Dana Tdk Masuk ke Rek Tujuan" (SLA 5, average 1.0, maximum 2),
   "Redeem Poin AF min 10.000 - Non Ancam Cls" (SLA 5, maximum 2) and "Setor Tunai Mesin CRM" (SLA 10, maximum 2).
7. **"Gagal Retain" categories look process-driven.** Together they are about 28,000 requests averaging exactly 7.0 days
   (23,300 of 23,345 in "Usage Too Low" closed in exactly 7) under targets of 8 days or 10 days. The same process therefore has
   different headroom depending on category.
8. **A few small categories breach often**, but the samples are tiny: "Minat Program Telesales" (18 of 18),
   "BLOK M18.MCH to BLOK F" (18 of 39) and "BLOK M to F" (27 of 276). Treat these as a watch list, not conclusions.
9. **Priority "Instan" shows no speed benefit** in the four categories checked: average days were within 0.14 days of "Reguler"
   (for example 7.00 vs 7.00 and 1.06 vs 1.07).

## Recommendations (what the data supports)

1. **Monitor by creation-date batch, not by monthly average.** Two batches caused 53% of breaches and were invisible in
   monthly numbers. Flag any batch with many cases still open one working day before its deadline.
2. **Investigate 2023-03-17 and 2023-05-02 with operations.** The data shows batch closing but not the cause.
3. **Review the loose targets (finding 6), after confirming they are not contractual or regulatory.** The data shows
   unused headroom; it cannot show that a shorter target is allowed or sensible.
4. **Check the "Gagal Retain" calibration (finding 7).** Confirm whether the fixed 7-day pattern is a deliberate process step.

## What this analysis cannot say

- **Why** the March and May batches closed late, or what changed in July (no staffing, workload or cause data).
- Whether the loose SLAs can be tightened (contract and regulation are unknown).
- Anything about requests that were still open: every record has a closed date, so open cases are not in the data.
- Whether results hold beyond this bank and this year.

## Data quality log

| Issue | Count | Handling |
|---|---|---|
| Account-open date missing | 65,580 of 71,080 (92.3%) | Kept in `complaints_clean`; not used |
| `product_name` empty | 65,580 (92.3%) | Not used |
| `product_type` empty | 37,059 (52.1%) | Not used |
| Numeric `amount` present | 7,674 of 71,080 (10.8%) | Not used |
| Malformed birth date (`01LL`) | 27 | Set to NULL; `DOB` day and month look like placeholders, so only the year is kept |
| Category values with stray spaces | 74 | Trimmed; the 69 categories did not change |
| `channel_name` values with stray spaces | 260 (e.g. `CRM `) | Trimmed |
| Cases closed before creation | 0 | None needed |

Other notes:
- Only 5,941 records (8.4%) are labeled "Complaint"; 82% are "Maintenance" and 9.7% "Transaction", so they are called service requests here.
- 97.6% of requests arrive by phone, so contact channel is not a useful split.
- Gender is recorded for all but one request (one record has the value "-"); it was not used in the analysis.
- `channel_name` holds complaint groups (such as `KK-CLOSE ACCOUNT`), not contact channels.
- Some categories have a few rows with a different SLA from the rest (for example 10 rows at SLA 10 in "Gagal Retain - Usage Too Low"); they were left as recorded.
