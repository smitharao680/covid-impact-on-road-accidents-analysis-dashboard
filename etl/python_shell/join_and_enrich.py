"""
AWS Glue Python Shell Job: Join & Enrich Datasets
--------------------------------------------------
Reads processed accident and COVID Parquet data from S3,
joins them on state + date, calculates rolling averages
and correlation metrics, then writes the curated dataset.

Job Type: Python Shell (1 DPU)
Python Version: 3.9
Additional Libraries: awswrangler, pandas
"""

import sys
import awswrangler as wr
import pandas as pd
import numpy as np
from awsglue.utils import getResolvedOptions

# Parse job arguments
args = getResolvedOptions(sys.argv, [
    'JOB_NAME',
    'S3_ACCIDENTS_PATH',
    'S3_COVID_PATH',
    'S3_OUTPUT_PATH',
    'GLUE_DATABASE'
])

ACCIDENTS_PATH = args['S3_ACCIDENTS_PATH']
COVID_PATH = args['S3_COVID_PATH']
OUTPUT_PATH = args['S3_OUTPUT_PATH']
DATABASE = args['GLUE_DATABASE']

print(f"Job: {args['JOB_NAME']}")
print(f"Accidents path: {ACCIDENTS_PATH}")
print(f"COVID path: {COVID_PATH}")
print(f"Output path: {OUTPUT_PATH}")

# ============================================================
# READ PROCESSED DATA
# ============================================================

print("Reading processed accidents data...")
df_accidents = wr.s3.read_parquet(path=ACCIDENTS_PATH, dataset=True)
print(f"  Accidents records: {len(df_accidents):,}")

print("Reading processed COVID data...")
df_covid = wr.s3.read_parquet(path=COVID_PATH, dataset=True)
print(f"  COVID records: {len(df_covid):,}")

# ============================================================
# AGGREGATE ACCIDENTS TO DAILY STATE-LEVEL
# ============================================================

print("Aggregating accidents by state and date...")

df_accidents['accident_date'] = pd.to_datetime(df_accidents['accident_date'])

df_acc_daily = df_accidents.groupby(['state', 'accident_date']).agg(
    accident_count=('id', 'count'),
    avg_severity=('severity', 'mean'),
    severe_accident_count=('severity', lambda x: (x >= 3).sum()),
    avg_temperature=('temperature(f)', 'mean'),
    avg_visibility=('visibility(mi)', 'mean'),
    cities_affected=('city', 'nunique')
).reset_index()

print(f"  Daily state-level records: {len(df_acc_daily):,}")

# ============================================================
# PREPARE COVID DATA FOR JOIN
# ============================================================

print("Preparing COVID data for join...")

df_covid['report_date'] = pd.to_datetime(df_covid['report_date'])

# Calculate daily new cases and deaths
df_covid = df_covid.sort_values(['state_abbrev', 'report_date'])
df_covid['new_cases'] = df_covid.groupby('state_abbrev')['confirmed_cases'].diff().fillna(0)
df_covid['new_deaths'] = df_covid.groupby('state_abbrev')['deaths'].diff().fillna(0)

# Clip negative values (data corrections)
df_covid['new_cases'] = df_covid['new_cases'].clip(lower=0)
df_covid['new_deaths'] = df_covid['new_deaths'].clip(lower=0)

# Calculate 7-day rolling averages
df_covid['new_cases_7day_avg'] = (
    df_covid.groupby('state_abbrev')['new_cases']
    .transform(lambda x: x.rolling(7, min_periods=1).mean())
)
df_covid['new_deaths_7day_avg'] = (
    df_covid.groupby('state_abbrev')['new_deaths']
    .transform(lambda x: x.rolling(7, min_periods=1).mean())
)

# Select columns for join
covid_join_cols = [
    'state_abbrev', 'report_date', 'confirmed_cases', 'deaths',
    'active_cases', 'incident_rate', 'new_cases', 'new_deaths',
    'new_cases_7day_avg', 'new_deaths_7day_avg'
]
df_covid_join = df_covid[covid_join_cols].copy()

# ============================================================
# JOIN DATASETS
# ============================================================

print("Joining accidents and COVID data...")

df_joined = df_acc_daily.merge(
    df_covid_join,
    left_on=['state', 'accident_date'],
    right_on=['state_abbrev', 'report_date'],
    how='left'
).drop(columns=['state_abbrev', 'report_date'])

print(f"  Joined records: {len(df_joined):,}")

# ============================================================
# ENRICH WITH CALCULATED METRICS
# ============================================================

print("Enriching with calculated metrics...")

# Date components
df_joined['year'] = df_joined['accident_date'].dt.year
df_joined['month'] = df_joined['accident_date'].dt.month
df_joined['week'] = df_joined['accident_date'].dt.isocalendar().week.astype(int)
df_joined['day_of_week'] = df_joined['accident_date'].dt.dayofweek  # 0=Monday

# COVID severity tier
conditions = [
    df_joined['new_cases_7day_avg'].isna(),
    df_joined['new_cases_7day_avg'] < 100,
    df_joined['new_cases_7day_avg'] < 1000,
    df_joined['new_cases_7day_avg'] < 5000,
]
choices = ['no_data', 'low', 'moderate', 'high']
df_joined['covid_severity_tier'] = np.select(conditions, choices, default='critical')

# COVID period classification
period_conditions = [
    df_joined['accident_date'] < '2020-03-01',
    df_joined['accident_date'] < '2020-06-01',
    df_joined['accident_date'] < '2020-12-01',
    df_joined['accident_date'] < '2021-06-01',
    df_joined['accident_date'] < '2022-01-01',
    df_joined['accident_date'] < '2022-06-01',
]
period_choices = [
    'pre_covid', 'lockdown', 'partial_reopening',
    'vaccination_rollout', 'delta_wave', 'omicron_wave'
]
df_joined['covid_period'] = np.select(period_conditions, period_choices, default='endemic_phase')

# Rolling accident averages (7-day and 30-day)
df_joined = df_joined.sort_values(['state', 'accident_date'])
df_joined['accidents_7day_avg'] = (
    df_joined.groupby('state')['accident_count']
    .transform(lambda x: x.rolling(7, min_periods=1).mean())
)
df_joined['accidents_30day_avg'] = (
    df_joined.groupby('state')['accident_count']
    .transform(lambda x: x.rolling(30, min_periods=1).mean())
)

# Year-over-year change (compare to same day previous year)
df_joined['accident_count_yoy'] = (
    df_joined.groupby(['state', 'month', df_joined['accident_date'].dt.day])['accident_count']
    .transform(lambda x: x.pct_change())
)

print(f"  Final enriched records: {len(df_joined):,}")
print(f"  Columns: {list(df_joined.columns)}")

# ============================================================
# WRITE OUTPUT TO S3
# ============================================================

print(f"Writing curated dataset to: {OUTPUT_PATH}")

wr.s3.to_parquet(
    df=df_joined,
    path=OUTPUT_PATH,
    dataset=True,
    mode='overwrite',
    partition_cols=['year', 'state'],
    database=DATABASE,
    table='joined_data',
    compression='snappy'
)

print("✓ Job completed successfully!")
print(f"  Total records written: {len(df_joined):,}")
print(f"  States covered: {df_joined['state'].nunique()}")
print(f"  Date range: {df_joined['accident_date'].min()} to {df_joined['accident_date'].max()}")
