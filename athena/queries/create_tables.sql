-- ============================================================
-- Athena Table Definitions for COVID Road Accident Dashboard
-- Run these after Glue ETL jobs have written processed data
-- ============================================================

-- Create database
CREATE DATABASE IF NOT EXISTS "covid-road-accident_db";

-- ============================================================
-- Processed Accidents Table
-- (Matches actual Glue Visual ETL output column names)
-- ============================================================
CREATE EXTERNAL TABLE IF NOT EXISTS "covid-road-accident_db".processed_accidents (
    id STRING,
    severity INT,
    start_lat DOUBLE,
    start_lng DOUBLE,
    city STRING,
    county STRING,
    `temperature(f)` DOUBLE,
    `humidity(%)` DOUBLE,
    `visibility(mi)` DOUBLE,
    `wind_speed(mph)` DOUBLE,
    weather_condition STRING,
    sunrise_sunset STRING,
    accident_date DATE,
    accident_year INT,
    accident_month INT,
    accident_hour INT,
    accident_day_of_week INT,
    accident_week INT,
    covid_period STRING
)
PARTITIONED BY (accident_date_partition DATE, state STRING)
STORED AS PARQUET
LOCATION 's3://covid-road-accident-data-653624236149-dev/processed/accidents/'
TBLPROPERTIES ('parquet.compression'='SNAPPY');

-- Load partitions
MSCK REPAIR TABLE "covid-road-accident_db".processed_accidents;

-- ============================================================
-- Processed COVID Table
-- ============================================================
CREATE EXTERNAL TABLE IF NOT EXISTS "covid-road-accident_db".processed_covid (
    state STRING,
    report_date DATE,
    confirmed_cases BIGINT,
    deaths BIGINT,
    recovered BIGINT,
    active_cases BIGINT,
    incident_rate DOUBLE,
    case_fatality_ratio DOUBLE,
    state_abbrev STRING,
    report_month INT,
    report_week INT
)
PARTITIONED BY (report_year INT, state_abbrev_partition STRING)
STORED AS PARQUET
LOCATION 's3://covid-road-accident-data-653624236149-dev/processed/covid/'
TBLPROPERTIES ('parquet.compression'='SNAPPY');

MSCK REPAIR TABLE "covid-road-accident_db".processed_covid;

-- ============================================================
-- Joined/Curated Table (main analytical table)
-- ============================================================
CREATE EXTERNAL TABLE IF NOT EXISTS "covid-road-accident_db".joined_data (
    accident_date DATE,
    accident_count INT,
    avg_severity DOUBLE,
    severe_accident_count INT,
    avg_temperature DOUBLE,
    avg_visibility DOUBLE,
    cities_affected INT,
    confirmed_cases BIGINT,
    deaths BIGINT,
    new_cases BIGINT,
    new_deaths BIGINT,
    new_cases_7day_avg DOUBLE,
    new_deaths_7day_avg DOUBLE,
    active_cases BIGINT,
    incident_rate DOUBLE,
    month INT,
    week INT,
    day_of_week INT,
    covid_severity_tier STRING,
    covid_period STRING,
    accidents_7day_avg DOUBLE,
    accidents_30day_avg DOUBLE,
    accident_count_yoy DOUBLE
)
PARTITIONED BY (year INT, state STRING)
STORED AS PARQUET
LOCATION 's3://covid-road-accident-data-653624236149-dev/curated/joined/'
TBLPROPERTIES ('parquet.compression'='SNAPPY');

MSCK REPAIR TABLE "covid-road-accident_db".joined_data;
