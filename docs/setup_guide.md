# Setup Guide

## Prerequisites

- AWS Account with admin or appropriate IAM permissions
- AWS CLI v2 installed and configured (`aws configure`)
- Python 3.9+
- Amazon QuickSight account (Author tier — free trial available)
- Kaggle account and API key

## Step 1: Download Data

### US Accidents Data
```bash
# Install Kaggle CLI
pip install kaggle

# Set up Kaggle API credentials
# Place kaggle.json in ~/.kaggle/kaggle.json

# Download the dataset
kaggle datasets download -d sobhanmoosavi/us-accidents -p data/raw/
unzip data/raw/us-accidents.zip -d data/raw/
```

### COVID-19 Data
```bash
# Clone Johns Hopkins COVID data repository
git clone https://github.com/CSSEGISandData/COVID-19.git data/raw/covid-repo

# Copy the daily reports we need
cp -r data/raw/covid-repo/csse_covid_19_data/csse_covid_19_daily_reports/ data/raw/covid/
```

## Step 2: Deploy AWS Infrastructure

### Deploy S3 Buckets
```bash
aws cloudformation deploy \
  --template-file infrastructure/cloudformation/s3-buckets.yaml \
  --stack-name covid-accident-s3 \
  --parameter-overrides \
    ProjectName=covid-road-accident \
    Environment=dev
```

### Deploy Glue Resources
```bash
# Get bucket names from S3 stack outputs
DATA_BUCKET=$(aws cloudformation describe-stacks \
  --stack-name covid-accident-s3 \
  --query 'Stacks[0].Outputs[?OutputKey==`DataLakeBucketName`].OutputValue' \
  --output text)

GLUE_BUCKET=$(aws cloudformation describe-stacks \
  --stack-name covid-accident-s3 \
  --query 'Stacks[0].Outputs[?OutputKey==`GlueScriptsBucketName`].OutputValue' \
  --output text)

aws cloudformation deploy \
  --template-file infrastructure/cloudformation/glue-resources.yaml \
  --stack-name covid-accident-glue \
  --capabilities CAPABILITY_NAMED_IAM \
  --parameter-overrides \
    ProjectName=covid-road-accident \
    Environment=dev \
    DataBucketName=$DATA_BUCKET \
    GlueScriptsBucketName=$GLUE_BUCKET
```

### Deploy Athena Resources
```bash
ATHENA_BUCKET=$(aws cloudformation describe-stacks \
  --stack-name covid-accident-s3 \
  --query 'Stacks[0].Outputs[?OutputKey==`AthenaResultsBucketName`].OutputValue' \
  --output text)

aws cloudformation deploy \
  --template-file infrastructure/cloudformation/athena-resources.yaml \
  --stack-name covid-accident-athena \
  --parameter-overrides \
    ProjectName=covid-road-accident \
    Environment=dev \
    AthenaResultsBucketName=$ATHENA_BUCKET
```

## Step 3: Upload Data and Scripts to S3

```bash
# Upload Python Shell script for the join job
aws s3 cp etl/python_shell/join_and_enrich.py s3://$GLUE_BUCKET/scripts/

# Upload raw data
bash etl/scripts/upload_to_s3.sh $DATA_BUCKET
```

## Step 4: Create Visual ETL Jobs in Glue Studio

Follow the step-by-step guide in [docs/visual_etl_guide.md](visual_etl_guide.md) to create:

1. **Process Accidents** — Visual ETL job that cleans and transforms accident CSV → Parquet
2. **Process COVID** — Visual ETL job that cleans and transforms COVID CSV → Parquet

The JSON blueprints in `etl/visual_etl/` document the exact node configuration.

## Step 5: Run ETL Pipeline

```bash
# 1. Run Visual ETL jobs (can run in parallel via Glue Console)
#    - Go to AWS Glue Studio → Jobs → Select job → Run
#    - Or via CLI:
aws glue start-job-run --job-name covid-road-accident-process-accidents
aws glue start-job-run --job-name covid-road-accident-process-covid

# 2. Wait for both to complete, then run the Python Shell join job:
aws glue start-job-run --job-name covid-road-accident-join-enrich

# 3. Run crawler to catalog the curated output
aws glue start-crawler --name covid-road-accident-curated-crawler
```

Monitor job progress in the AWS Glue Console or via CLI:
```bash
# Check Visual ETL job status
aws glue get-job-run --job-name covid-road-accident-process-accidents --run-id <RUN_ID>

# Check Python Shell job status
aws glue get-job-run --job-name covid-road-accident-join-enrich --run-id <RUN_ID>
```

## Step 6: Verify with Athena

```bash
# Run the create tables SQL in Athena Console
# Or use the AWS CLI:
aws athena start-query-execution \
  --query-string "SELECT COUNT(*) FROM \"covid-road-accident_db\".joined_data" \
  --work-group covid-road-accident-workgroup-dev \
  --query-execution-context Database="covid-road-accident_db"
```

## Step 7: Connect Amazon QuickSight

### Initial QuickSight Setup
1. Sign up for QuickSight at [quicksight.aws.amazon.com](https://quicksight.aws.amazon.com)
   - Choose **Enterprise** edition (free 30-day trial)
   - Select your AWS region (same as your S3/Athena resources)
2. Grant QuickSight access to AWS services:
   - Go to: Manage QuickSight → Security & Permissions
   - Enable: Amazon Athena, Amazon S3 (select your data bucket)

### Create Data Source
1. QuickSight → Datasets → New Dataset → **Athena**
2. Data source name: `covid-accident-athena`
3. Workgroup: `covid-road-accident-workgroup-dev`
4. Click "Create data source"
5. Select database: `covid-road-accident_db`
6. Select table: `joined_data`
7. Choose **Import to SPICE** for best performance
8. Click "Visualize"

### Build the Dashboard
See `quicksight/dashboard_config.md` for the full dashboard design including:
- Calculated fields and parameters
- Visual types and field mappings for each sheet
- Color theme and styling
- Publishing and sharing options

### Recommended QuickSight Visuals
- **KPI:** Total accidents, lockdown reduction %, correlation
- **Line Chart:** Monthly accident trends with COVID wave overlay
- **Filled Map:** State-level accident reduction choropleth
- **Horizontal Bar:** Top 10 states by accident reduction
- **Scatter Plot:** COVID case rate vs accident rate
- **Heat Map:** Hour of day × day of week accident frequency
- **Combo Chart:** Dual-axis accidents + COVID cases over time

## Step 8: Push to GitHub

```bash
git init
git add .
git commit -m "Initial commit: COVID x Road Accident Analysis Dashboard"
git branch -M main
git remote add origin https://github.com/<your-username>/covid-road-accident-dashboard.git
git push -u origin main
```

## Cost Estimates (Dev/Testing)

| Service | Estimated Monthly Cost |
|---------|----------------------|
| S3 (10 GB) | ~$0.23 |
| Glue Visual ETL (2 jobs × G.1X × 10 min) | ~$0.88 per run |
| Glue Python Shell (1 DPU × 5 min) | ~$0.44 per run |
| Athena (10 GB scanned) | ~$0.05 per query |
| QuickSight (Author, 1 user) | ~$9/month (or free trial) |
| **Total (light usage)** | **< $12/month** |

## Troubleshooting

- **Glue job fails:** Check CloudWatch logs at `/aws-glue/jobs/error`
- **Athena table empty:** Run `MSCK REPAIR TABLE` to load new partitions
- **QuickSight can't see Athena tables:** Verify QuickSight has Athena + S3 permissions in Security & Permissions
- **SPICE import fails:** Check that the dataset size is within your SPICE capacity (1 GB free per author)
- **S3 access denied:** Check the Glue IAM role has correct bucket permissions
