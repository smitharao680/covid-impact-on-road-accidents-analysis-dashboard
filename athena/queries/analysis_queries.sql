-- ============================================================
-- Analysis Queries for COVID Road Accident Dashboard
-- These queries power the QuickSight dashboard visuals
-- ============================================================

-- ============================================================
-- 1. OVERALL TREND: Monthly accidents before vs during COVID
-- ============================================================
SELECT
    year,
    month,
    covid_period,
    SUM(accident_count) AS total_accidents,
    AVG(avg_severity) AS mean_severity,
    SUM(severe_accident_count) AS severe_accidents
FROM "covid-road-accident_db".joined_data
WHERE year BETWEEN 2019 AND 2022
GROUP BY year, month, covid_period
ORDER BY year, month;

-- ============================================================
-- 2. STATE COMPARISON: Accident reduction during lockdown
-- ============================================================
SELECT
    state,
    covid_period,
    SUM(accident_count) AS total_accidents,
    AVG(accidents_7day_avg) AS avg_daily_accidents,
    AVG(avg_severity) AS mean_severity
FROM "covid-road-accident_db".joined_data
WHERE covid_period IN ('pre_covid', 'lockdown', 'partial_reopening')
GROUP BY state, covid_period
ORDER BY state, covid_period;

-- ============================================================
-- 3. CORRELATION: COVID cases vs accident count by state
-- ============================================================
SELECT
    state,
    week,
    year,
    SUM(accident_count) AS weekly_accidents,
    AVG(new_cases_7day_avg) AS avg_daily_covid_cases,
    AVG(avg_severity) AS avg_accident_severity,
    covid_severity_tier
FROM "covid-road-accident_db".joined_data
WHERE year BETWEEN 2020 AND 2022
GROUP BY state, week, year, covid_severity_tier
ORDER BY state, year, week;

-- ============================================================
-- 4. DAY OF WEEK + COVID PERIOD: How accident patterns shifted
-- ============================================================
SELECT
    covid_period,
    day_of_week,
    SUM(accident_count) AS total_accidents,
    AVG(avg_severity) AS mean_severity
FROM "covid-road-accident_db".joined_data
WHERE year BETWEEN 2019 AND 2022
GROUP BY covid_period, day_of_week
ORDER BY covid_period, day_of_week;

-- ============================================================
-- 5. DAY OF WEEK ANALYSIS: Weekday vs weekend patterns
-- ============================================================
SELECT
    covid_period,
    day_of_week,
    SUM(accident_count) AS total_accidents,
    AVG(avg_severity) AS mean_severity,
    AVG(new_cases_7day_avg) AS avg_covid_cases
FROM "covid-road-accident_db".joined_data
WHERE year BETWEEN 2019 AND 2022
GROUP BY covid_period, day_of_week
ORDER BY covid_period, day_of_week;

-- ============================================================
-- 6. TOP 10 STATES: Highest accident reduction during lockdown
-- ============================================================
WITH pre_covid AS (
    SELECT state, AVG(accident_count) AS avg_daily_pre
    FROM "covid-road-accident_db".joined_data
    WHERE covid_period = 'pre_covid'
    GROUP BY state
),
lockdown AS (
    SELECT state, AVG(accident_count) AS avg_daily_lockdown
    FROM "covid-road-accident_db".joined_data
    WHERE covid_period = 'lockdown'
    GROUP BY state
)
SELECT
    p.state,
    p.avg_daily_pre,
    l.avg_daily_lockdown,
    ROUND((p.avg_daily_pre - l.avg_daily_lockdown) / p.avg_daily_pre * 100, 2) AS pct_reduction
FROM pre_covid p
JOIN lockdown l ON p.state = l.state
ORDER BY pct_reduction DESC
LIMIT 10;

-- ============================================================
-- 7. SEVERITY DISTRIBUTION: By COVID severity tier
-- ============================================================
SELECT
    covid_severity_tier,
    ROUND(AVG(avg_severity), 2) AS mean_accident_severity,
    SUM(accident_count) AS total_accidents,
    SUM(severe_accident_count) AS severe_accidents,
    ROUND(CAST(SUM(severe_accident_count) AS DOUBLE) / SUM(accident_count) * 100, 2) AS severe_pct
FROM "covid-road-accident_db".joined_data
WHERE year BETWEEN 2020 AND 2022
GROUP BY covid_severity_tier
ORDER BY covid_severity_tier;

-- ============================================================
-- 8. RECOVERY ANALYSIS: How quickly did accidents return to normal
-- ============================================================
SELECT
    state,
    year,
    month,
    SUM(accident_count) AS monthly_accidents,
    AVG(accidents_30day_avg) AS rolling_30day_avg
FROM "covid-road-accident_db".joined_data
WHERE year BETWEEN 2019 AND 2022
GROUP BY state, year, month
ORDER BY state, year, month;
