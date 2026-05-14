#!/bin/bash
# Upload raw data files to S3
# Usage: ./upload_to_s3.sh <bucket-name>

set -e

BUCKET_NAME=${1:-"covid-road-accident-data"}
RAW_DATA_DIR="../../data/raw"

echo "============================================"
echo "Uploading raw data to S3 bucket: $BUCKET_NAME"
echo "============================================"

# Check if AWS CLI is configured
if ! aws sts get-caller-identity > /dev/null 2>&1; then
    echo "ERROR: AWS CLI is not configured. Run 'aws configure' first."
    exit 1
fi

# Upload accident data
echo ""
echo "Uploading accident data..."
if [ -f "$RAW_DATA_DIR/US_Accidents.csv" ]; then
    aws s3 cp "$RAW_DATA_DIR/US_Accidents.csv" \
        "s3://$BUCKET_NAME/raw/accidents/US_Accidents.csv" \
        --storage-class INTELLIGENT_TIERING
    echo "  ✓ Accident data uploaded"
else
    echo "  ✗ US_Accidents.csv not found in $RAW_DATA_DIR"
    echo "    Download from: https://www.kaggle.com/datasets/sobhanmoosavi/us-accidents"
fi

# Upload COVID data
echo ""
echo "Uploading COVID data..."
if [ -d "$RAW_DATA_DIR/covid" ]; then
    aws s3 sync "$RAW_DATA_DIR/covid/" \
        "s3://$BUCKET_NAME/raw/covid/" \
        --storage-class INTELLIGENT_TIERING
    echo "  ✓ COVID data uploaded"
else
    echo "  ✗ COVID data directory not found in $RAW_DATA_DIR/covid/"
    echo "    Clone from: https://github.com/CSSEGISandData/COVID-19"
fi

echo ""
echo "============================================"
echo "Upload complete!"
echo "============================================"
echo ""
echo "Verify with: aws s3 ls s3://$BUCKET_NAME/raw/ --recursive --summarize"
