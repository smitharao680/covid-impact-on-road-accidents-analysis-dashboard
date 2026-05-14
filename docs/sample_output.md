# Sample Output / Expected Results

This document shows what the final curated dataset looks like after the ETL pipeline runs, so you know what to expect before deploying.

---

## Curated Dataset: `joined_data` Table

After all three ETL jobs complete, the `curated/joined/` folder in S3 contains a Parquet dataset with this structure:

### Sample Rows

| accident_date | state | accident_count | avg_severity | severe_accident_count | confirmed_cases | new_cases | new_cases_7day_avg | covid_period | covid_severity_tier | accidents_7day_avg |
|---|---|---|---|---|---|---|---|---|---|---|
| 2019-06-15 | CA | 142 | 2.3 | 38 | NULL | NULL | NULL | pre_covid | no_data | 138.4 |
| 2019-06-15 | TX | 98 | 2.1 | 22 | NULL | NULL | NULL | pre_covid | no_data | 95.7 |
| 2020-03-20 | CA | 87 | 2.4 | 25 | 1,364 | 231 | 189.3 | lockdown | moderate | 112.6 |
| 2020-03-20 | NY | 45 | 2.6 | 18 | 10,356 | 3,254 | 2,847.1 | lockdown | high | 89.3 |
| 2020-04-10 | CA | 52 | 2.1 | 12 | 22,348 | 1,845 | 1,623.4 | lockdown | high | 68.2 |
| 2020-04-10 | TX | 61 | 2.0 | 14 | 12,516 | 987 | 876.5 | lockdown | moderate | 72.4 |
| 2020-07-15 | FL | 112 | 2.5 | 35 | 291,629 | 13,965 | 11,234.8 | partial_reopening | critical | 105.8 |
| 2021-01-10 | CA | 95 | 2.2 | 28 | 2,845,612 | 42,156 | 38,456.2 | vaccination_rollout | critical | 98.3 |
| 2021-08-15 | TX | 108 | 2.3 | 31 | 3,456,789 | 18,234 | 15,678.9 | delta_wave | critical | 102.1 |
| 2022-03-10 | NY | 78 | 2.1 | 19 | 5,123,456 | 2,345 | 3,456.7 | omicron_wave | high | 82.4 |

> **Note:** These are illustrative values showing the expected data shape. Actual numbers will vary.

---

## Key Metrics Summary (Expected)

After running the full pipeline on the complete dataset, you should see approximately:

| Metric | Expected Value |
|--------|---------------|
| Total records | ~500,000 - 800,000 (daily state-level rows) |
| Date range | 2016 – 2023 |
| States covered | 49-51 (including DC) |
| COVID period coverage | 7 distinct periods |
| Columns | 22 |

---

## Athena Query Results Examples

### Query: Accident Reduction During Lockdown

```sql
SELECT covid_period, SUM(accident_count) as total, AVG(avg_severity) as severity
FROM joined_data
WHERE state = 'CA'
GROUP BY covid_period
ORDER BY covid_period;
```

**Expected Output:**

| covid_period | total | severity |
|---|---|---|
| pre_covid | 245,832 | 2.31 |
| lockdown | 18,456 | 2.18 |
| partial_reopening | 67,234 | 2.25 |
| vaccination_rollout | 78,912 | 2.28 |
| delta_wave | 82,345 | 2.35 |
| omicron_wave | 74,567 | 2.30 |
| endemic_phase | 89,123 | 2.33 |

**Key Insight:** ~60-70% reduction in accidents during the initial lockdown period compared to pre-COVID averages.

---

### Query: Top States by Accident Reduction

```sql
-- Percentage reduction during lockdown vs pre-COVID
SELECT state,
       pre_avg,
       lockdown_avg,
       ROUND((pre_avg - lockdown_avg) / pre_avg * 100, 1) AS pct_reduction
FROM (...)
ORDER BY pct_reduction DESC
LIMIT 5;
```

**Expected Output:**

| state | pre_avg | lockdown_avg | pct_reduction |
|---|---|---|---|
| NY | 89.2 | 28.4 | 68.2% |
| NJ | 52.1 | 17.8 | 65.8% |
| CA | 138.4 | 52.3 | 62.2% |
| IL | 45.6 | 18.2 | 60.1% |
| MA | 32.8 | 13.5 | 58.8% |

**Key Insight:** States with stricter lockdown policies (NY, NJ, CA) saw the largest accident reductions.

---

### Query: COVID Severity vs Accident Severity

```sql
SELECT covid_severity_tier,
       AVG(avg_severity) as mean_accident_severity,
       SUM(accident_count) as total_accidents
FROM joined_data
WHERE year BETWEEN 2020 AND 2022
GROUP BY covid_severity_tier;
```

**Expected Output:**

| covid_severity_tier | mean_accident_severity | total_accidents |
|---|---|---|
| low | 2.28 | 312,456 |
| moderate | 2.25 | 245,678 |
| high | 2.31 | 189,234 |
| critical | 2.35 | 156,789 |

**Key Insight:** Fewer accidents during high COVID periods, but those that occurred tended to be slightly more severe (possibly due to higher speeds on emptier roads).

---

## QuickSight Dashboard Preview

The final dashboard should display these key visuals:

### Page 1: Executive Summary KPIs
```
┌─────────────────┬─────────────────┬─────────────────┬─────────────────┐
│  Total Accidents│  Lockdown Drop  │  Peak Reduction │  Correlation    │
│   7.7 Million   │    -63.2%       │  April 2020     │    -0.42        │
└─────────────────┴─────────────────┴─────────────────┴─────────────────┘
```

### Page 2: Trend Line (Monthly Accidents)
```
Accidents
  ▲
  │         ╭──╮
  │    ╭───╮│  │╭───╮                    ╭───╮╭──╮
  │───╮│   ││  ││   │              ╭────╮│   ││  │╭──
  │   ││   ││  ││   │         ╭───╮│    ││   ││  ││
  │   ││   ││  ││   │    ╭───╮│   ││    ││   ││  ││
  │   ││   ││  ││   │╭──╮│   ││   ││    ││   ││  ││
  │   ╰╯   ╰╯  ╰╯   ╰╯  ╰╯   ╰╯   ╰╯    ╰╯   ╰╯  ╰╯
  └──────────────────────────────────────────────────────▶ Time
  2019        2020         2021          2022       2023
                 ▲
                 │
           Lockdown dip
```

### Page 3: State Map
- Choropleth showing % accident reduction by state
- Darker = larger reduction during lockdown
- Expected: Northeast and West Coast show deepest reductions

---

## File Sizes (Expected)

| Layer | Format | Approximate Size |
|-------|--------|-----------------|
| Raw accidents | CSV | ~1.5 GB |
| Raw COVID | CSV | ~50 MB |
| Processed accidents | Parquet | ~400 MB |
| Processed COVID | Parquet | ~15 MB |
| Curated joined | Parquet | ~200 MB |

Parquet compression typically achieves 60-80% reduction vs CSV.
