# COVID x Road Accident Analysis Dashboard

## Overview

This project analyzes the impact of COVID-19 lockdowns and restrictions on road accident patterns in the United States. It combines COVID-19 case/death data with US road accident data to uncover trends, correlations, and insights — visualized through an interactive Amazon QuickSight dashboard.

## Architecture

![Architecture Diagram](docs/architecture_diagram.svg)

```
┌─────────────────┐     ┌──────────────┐     ┌───────────────────────────┐
│  Data Sources   │────▶│  Amazon S3   │────▶│  AWS Glue Visual ETL      │
│  (CSV/API)      │     │  (Raw Zone)  │     │  (Clean & Transform)      │
└─────────────────┘     └──────────────┘     └───────────────────────────┘
                                                          │
                                                          ▼
                                              ┌───────────────────────────┐
                                              │  Amazon S3 (Processed)    │
                                              └───────────────────────────┘
                                                          │
                                                          ▼
┌─────────────────┐     ┌──────────────┐     ┌───────────────────────────┐
│  QuickSight     │◀────│ Amazon Athena│◀────│  AWS Glue Python Shell    │
│   Dashboard     │     │  (SQL Query) │     │  (Join & Enrich)          │
└─────────────────┘     └──────────────┘     └───────────────────────────┘
```

## Tech Stack

| Component | Technology |
|-----------|-----------|
| Storage | Amazon S3 |
| ETL (Cleaning) | AWS Glue Visual ETL (No-code) |
| ETL (Enrichment) | AWS Glue Python Shell (pandas + awswrangler) |
| Query Engine | Amazon Athena |
| Visualization | Amazon QuickSight |
| Infrastructure | AWS CloudFormation |
| Version Control | GitHub |

## Data Sources

### US Road Accident Data
- **Source:** [US Accidents (Kaggle)](https://www.kaggle.com/datasets/sobhanmoosavi/us-accidents)
- **Coverage:** 2016–2023, ~7.7 million records
- **Key Fields:** Severity, Start_Time, State, City, Weather_Condition, Visibility, etc.

### COVID-19 Data
- **Source:** [Johns Hopkins CSSE COVID-19 Dataset](https://github.com/CSSEGISandData/COVID-19)
- **Coverage:** January 2020 – March 2023
- **Key Fields:** Date, State, Confirmed Cases, Deaths

## Project Structure

```
covid-road-accident-dashboard/
├── README.md
├── data/
│   ├── raw/                        # Raw source data (not committed)
│   └── sample/                     # Small sample files for testing
├── etl/
│   ├── visual_etl/                 # Glue Visual ETL job blueprints (JSON)
│   │   ├── process_accidents.json
│   │   └── process_covid.json
│   ├── python_shell/               # Glue Python Shell scripts
│   │   └── join_and_enrich.py
│   └── scripts/                    # Utility scripts
│       ├── upload_to_s3.sh
│       └── run_crawler.sh
├── infrastructure/
│   └── cloudformation/
│       ├── s3-buckets.yaml
│       ├── glue-resources.yaml
│       ├── athena-resources.yaml
│       └── quicksight-resources.yaml
├── athena/
│   ├── queries/                    # Athena SQL queries
│   │   ├── create_tables.sql
│   │   └── analysis_queries.sql
│   └── results/                    # Athena query result screenshots
│       ├── query2_state_comparison.png
│       ├── query3_correlation.png
│       ├── query4_day_of_week_period.png
│       └── query7_severity_distribution.png
├── quicksight/
│   ├── manifest.json               # QuickSight S3 data source manifest
│   ├── dashboard_config.md         # Dashboard design & calculated fields
│   └── dashboard_screenshots/      # QuickSight visualization screenshots
│       ├── covid_period_summary.png
│       ├── query1_monthly_trend.png
│       ├── query5_day_of_week.png
│       ├── query6_top10_states_lockdown.png
│       ├── query8_recovery_analysis.png
│       └── custom_sql_query_output.png
├── docs/
│   ├── data_dictionary.md
│   ├── setup_guide.md
│   └── visual_etl_guide.md        # How to recreate Visual ETL jobs
└── .gitignore
```

## Key Analysis Questions

1. How did road accident frequency change during COVID lockdown periods?
2. Which states saw the largest drop/increase in accidents during peak COVID waves?
3. Is there a correlation between COVID case surges and accident severity?
4. How did accident patterns (time of day, day of week) shift during the pandemic?
5. Did weather-related accidents change proportionally during lockdowns?

## Setup & Deployment

See [docs/setup_guide.md](docs/setup_guide.md) for detailed instructions.

### Prerequisites
- AWS Account with appropriate IAM permissions
- AWS CLI configured
- Python 3.9+
- Amazon QuickSight account (Author tier — free trial available)
- Kaggle API key (for downloading accident data)

### Quick Start

```bash
# 1. Clone the repository
git clone https://github.com/<your-username>/covid-road-accident-dashboard.git

# 2. Deploy AWS infrastructure
aws cloudformation deploy --template-file infrastructure/cloudformation/s3-buckets.yaml --stack-name covid-accident-s3

# 3. Upload raw data to S3
bash etl/scripts/upload_to_s3.sh

# 4. Create Visual ETL jobs in Glue Studio (see docs/visual_etl_guide.md)
#    - Process Accidents (clean & transform)
#    - Process COVID (clean & transform)

# 5. Run Python Shell job for join & enrichment
aws glue start-job-run --job-name covid-accident-join-enrich

# 6. Connect QuickSight to Athena and build dashboard
```

## Dashboard Preview

### QuickSight Visualizations

![Total Accidents by COVID Period](quicksight/dashboard_screenshots/covid_period_summary.png)

![Monthly Accident Trend (2019–2022)](quicksight/dashboard_screenshots/query1_monthly_trend.png)

![Day of Week: Pre-COVID vs Lockdown](quicksight/dashboard_screenshots/query5_day_of_week.png)

![Top 10 States During Lockdown](quicksight/dashboard_screenshots/query6_top10_states_lockdown.png)

![Recovery Analysis: 30-Day Avg by State](quicksight/dashboard_screenshots/query8_recovery_analysis.png)

![Custom SQL Query Output](quicksight/dashboard_screenshots/custom_sql_query_output.png)

### Athena Query Results

![State Comparison](athena/results/query2_state_comparison.png)

![COVID Cases vs Accidents Correlation](athena/results/query3_correlation.png)

![Day of Week + COVID Period](athena/results/query4_day_of_week_period.png)

![Severity Distribution by COVID Tier](athena/results/query7_severity_distribution.png)

See [quicksight/dashboard_config.md](quicksight/dashboard_config.md) for the full visual configuration and [docs/sample_output.md](docs/sample_output.md) for expected query results.

## Environment Setup

Copy the example environment file and fill in your values:
```bash
cp .env.example .env
```

See [.env.example](.env.example) for all required configuration variables.

## License

MIT License
