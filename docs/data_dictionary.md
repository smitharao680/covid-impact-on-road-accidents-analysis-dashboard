# Data Dictionary

## Source Datasets

### US Accidents Dataset (Kaggle)
| Field | Type | Description |
|-------|------|-------------|
| ID | String | Unique accident identifier |
| Severity | Integer | Severity of accident (1-4, 4 being most severe) |
| Start_Time | Timestamp | When the accident started |
| End_Time | Timestamp | When the accident impact ended |
| Start_Lat | Double | Latitude of accident location |
| Start_Lng | Double | Longitude of accident location |
| City | String | City where accident occurred |
| County | String | County where accident occurred |
| State | String | State abbreviation (2-letter) |
| Temperature(F) | Double | Temperature in Fahrenheit |
| Humidity(%) | Double | Humidity percentage |
| Visibility(mi) | Double | Visibility in miles |
| Wind_Speed(mph) | Double | Wind speed in mph |
| Weather_Condition | String | Weather condition description |
| Sunrise_Sunset | String | Day or Night |

### COVID-19 Dataset (Johns Hopkins CSSE)
| Field | Type | Description |
|-------|------|-------------|
| Province_State | String | US state name |
| Last_Update | Timestamp | Last data update time |
| Confirmed | Long | Total confirmed cases |
| Deaths | Long | Total deaths |
| Recovered | Long | Total recovered |
| Active | Long | Active cases |
| Incident_Rate | Double | Cases per 100,000 population |
| Case_Fatality_Ratio | Double | Deaths / Confirmed ratio |

## Processed/Curated Fields

### Joined Dataset (Final Analytical Table)
| Field | Type | Description |
|-------|------|-------------|
| accident_date | Date | Date of accidents |
| state | String | State abbreviation |
| accident_count | Integer | Number of accidents that day in state |
| avg_severity | Double | Average severity (1-4) |
| severe_accident_count | Integer | Accidents with severity >= 3 |
| avg_temperature | Double | Average temperature (F) |
| avg_visibility | Double | Average visibility (miles) |
| cities_affected | Integer | Number of distinct cities with accidents |
| confirmed_cases | Long | Cumulative COVID cases in state |
| deaths | Long | Cumulative COVID deaths in state |
| new_cases | Long | New COVID cases that day |
| new_deaths | Long | New COVID deaths that day |
| new_cases_7day_avg | Double | 7-day rolling average of new cases |
| new_deaths_7day_avg | Double | 7-day rolling average of new deaths |
| active_cases | Long | Active COVID cases |
| incident_rate | Double | COVID cases per 100K population |
| year | Integer | Year (partition key) |
| month | Integer | Month (1-12) |
| week | Integer | Week of year (1-52) |
| day_of_week | Integer | Day of week (0=Monday, 6=Sunday) |
| covid_severity_tier | String | COVID severity: low/moderate/high/critical |
| covid_period | String | COVID timeline period classification |
| accidents_7day_avg | Double | 7-day rolling average of accidents |
| accidents_30day_avg | Double | 30-day rolling average of accidents |

### COVID Period Classifications
| Period | Date Range | Description |
|--------|-----------|-------------|
| pre_covid | Before 2020-03-01 | Before pandemic declaration |
| lockdown | 2020-03-01 to 2020-05-31 | Initial lockdown phase |
| partial_reopening | 2020-06-01 to 2020-11-30 | States began reopening |
| vaccination_rollout | 2020-12-01 to 2021-05-31 | Vaccines became available |
| delta_wave | 2021-06-01 to 2021-12-31 | Delta variant surge |
| omicron_wave | 2022-01-01 to 2022-05-31 | Omicron variant surge |
| endemic_phase | After 2022-06-01 | Transition to endemic |

### COVID Severity Tiers
| Tier | 7-Day Avg New Cases | Description |
|------|-------------------|-------------|
| no_data | NULL | No COVID data available |
| low | < 100 | Minimal community spread |
| moderate | 100 - 999 | Moderate spread |
| high | 1,000 - 4,999 | Significant spread |
| critical | >= 5,000 | Critical outbreak level |
