# Glue Visual ETL Guide

This guide walks you through creating the Visual ETL jobs in AWS Glue Studio. These jobs handle the data cleaning and transformation for both the accidents and COVID datasets.

## Why Visual ETL?

- **No-code pipeline** — drag-and-drop nodes in Glue Studio
- **Auto-generated code** — Glue generates optimized PySpark behind the scenes
- **Visual documentation** — pipeline diagrams are self-explanatory
- **Quick iteration** — preview data at each node without running the full job

## Prerequisites

- AWS Console access with Glue permissions
- S3 buckets deployed (run `s3-buckets.yaml` CloudFormation stack first)
- Raw data uploaded to S3

---

## Job 1: Process Accidents

### Step-by-Step in Glue Studio

1. **Open AWS Glue Studio** → Create Job → Visual with a source and target

2. **Add Source Node: Amazon S3**
   - S3 URL: `s3://YOUR_BUCKET/raw/accidents/`
   - Data format: CSV
   - First row as header: Yes
   - Infer schema: Yes

3. **Add Transform: SelectFields**
   - Keep only: ID, Severity, Start_Time, End_Time, Start_Lat, Start_Lng,
     City, County, State, Temperature(F), Humidity(%), Visibility(mi),
     Wind_Speed(mph), Weather_Condition, Sunrise_Sunset

4. **Add Transform: ApplyMapping (Rename)**
   - Temperature(F) → temperature_f (double)
   - Humidity(%) → humidity_pct (double)
   - Visibility(mi) → visibility_mi (double)
   - Wind_Speed(mph) → wind_speed_mph (double)
   - Severity → severity (int)
   - State → state (string)

5. **Add Transform: Derived Column (Date Fields)**
   Add SQL expressions:
   ```sql
   accident_date = to_date(Start_Time)
   accident_year = year(to_timestamp(Start_Time))
   accident_month = month(to_timestamp(Start_Time))
   accident_hour = hour(to_timestamp(Start_Time))
   accident_day_of_week = dayofweek(to_timestamp(Start_Time))
   accident_week = weekofyear(to_timestamp(Start_Time))
   ```

6. **Add Transform: Derived Column (COVID Period)**
   ```sql
   covid_period = CASE
     WHEN accident_date < '2020-03-01' THEN 'pre_covid'
     WHEN accident_date < '2020-06-01' THEN 'lockdown'
     WHEN accident_date < '2020-12-01' THEN 'partial_reopening'
     WHEN accident_date < '2021-06-01' THEN 'vaccination_rollout'
     WHEN accident_date < '2022-01-01' THEN 'delta_wave'
     WHEN accident_date < '2022-06-01' THEN 'omicron_wave'
     ELSE 'endemic_phase'
   END
   ```

7. **Add Transform: Filter**
   - Condition: `accident_date IS NOT NULL AND state IS NOT NULL`

8. **Add Transform: DropFields**
   - Drop: Start_Time, End_Time

9. **Add Target: Amazon S3**
   - S3 URL: `s3://YOUR_BUCKET/processed/accidents/`
   - Format: Parquet
   - Compression: Snappy
   - Partition keys: accident_year, state

10. **Job Details**
    - Name: `covid-road-accident-process-accidents`
    - IAM Role: Select the Visual ETL role from CloudFormation output
    - Worker type: G.1X
    - Number of workers: 5
    - Job timeout: 120 minutes

11. **Save and Run**

### Pipeline Diagram
```
[S3 CSV Source] → [SelectFields] → [ApplyMapping/Rename] → [Derived: Dates]
    → [Derived: COVID Period] → [Filter Nulls] → [DropFields] → [S3 Parquet Target]
```

---

## Job 2: Process COVID

### Step-by-Step in Glue Studio

1. **Add Source Node: Amazon S3**
   - S3 URL: `s3://YOUR_BUCKET/raw/covid/`
   - Data format: CSV
   - First row as header: Yes

2. **Add Transform: Filter (US Only)**
   - Condition: `Country_Region = 'US'`

3. **Add Transform: Filter (Valid States)**
   - Condition: `Province_State IN ('Alabama', 'Alaska', ... , 'Wyoming', 'District of Columbia')`
   - (Full list in the JSON blueprint: `etl/visual_etl/process_covid.json`)

4. **Add Transform: ApplyMapping**
   - Province_State → state (string)
   - Last_Update → report_date (date)
   - Confirmed → confirmed_cases (long)
   - Deaths → deaths (long)
   - Recovered → recovered (long)
   - Active → active_cases (long)
   - Incident_Rate → incident_rate (double)
   - Case_Fatality_Ratio → case_fatality_ratio (double)

5. **Add Transform: Derived Column (State Abbreviation)**
   ```sql
   state_abbrev = CASE state
     WHEN 'Alabama' THEN 'AL'
     WHEN 'Alaska' THEN 'AK'
     WHEN 'Arizona' THEN 'AZ'
     ...
     WHEN 'Wyoming' THEN 'WY'
     WHEN 'District of Columbia' THEN 'DC'
   END
   ```
   (Full mapping in `etl/visual_etl/process_covid.json`)

6. **Add Transform: Derived Column (Date Fields)**
   ```sql
   report_year = year(report_date)
   report_month = month(report_date)
   report_week = weekofyear(report_date)
   ```

7. **Add Transform: Filter**
   - Condition: `report_date IS NOT NULL`

8. **Add Target: Amazon S3**
   - S3 URL: `s3://YOUR_BUCKET/processed/covid/`
   - Format: Parquet
   - Compression: Snappy
   - Partition keys: report_year, state_abbrev

9. **Job Details**
    - Name: `covid-road-accident-process-covid`
    - IAM Role: Visual ETL role
    - Worker type: G.1X
    - Number of workers: 3
    - Job timeout: 60 minutes

10. **Save and Run**

### Pipeline Diagram
```
[S3 CSV Source] → [Filter: US] → [Filter: Valid States] → [ApplyMapping]
    → [Derived: State Abbrev] → [Derived: Dates] → [Filter Nulls] → [S3 Parquet Target]
```

---

## Job 3: Join & Enrich (Python Shell)

This job is **not** Visual ETL — it's a Python Shell job because it requires:
- Window functions (rolling averages)
- Complex aggregations
- Multi-dataset joins with enrichment

The script is at `etl/python_shell/join_and_enrich.py` and is deployed via CloudFormation.

### Running the Python Shell Job
```bash
aws glue start-job-run \
  --job-name covid-road-accident-join-enrich \
  --arguments '{
    "--S3_ACCIDENTS_PATH": "s3://YOUR_BUCKET/processed/accidents/",
    "--S3_COVID_PATH": "s3://YOUR_BUCKET/processed/covid/",
    "--S3_OUTPUT_PATH": "s3://YOUR_BUCKET/curated/joined/",
    "--GLUE_DATABASE": "covid_road_accident_db"
  }'
```

---

## Full Pipeline Execution Order

```
1. Visual ETL: Process Accidents  ──┐
                                    ├──▶  3. Python Shell: Join & Enrich  ──▶  4. Crawler
2. Visual ETL: Process COVID  ──────┘
```

Jobs 1 and 2 can run in parallel. Job 3 depends on both completing first.

---

## Tips

- **Data Preview:** Use the "Data preview" tab on any node to see sample output before running
- **Bookmarks:** Save your Visual ETL job as a bookmark for quick access
- **Export:** You can export the auto-generated script from Job Details → Script tab
- **Monitoring:** Check job runs in Glue Console → Monitoring → Job runs
