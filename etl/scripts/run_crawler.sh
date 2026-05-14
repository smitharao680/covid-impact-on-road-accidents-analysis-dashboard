#!/bin/bash
# Run AWS Glue Crawler to catalog the curated data
# Usage: ./run_crawler.sh

set -e

echo "============================================"
echo "Running AWS Glue Crawler"
echo "============================================"

# Start the curated data crawler
echo "Starting curated data crawler..."
aws glue start-crawler --name covid-road-accident-curated-crawler
echo "  ✓ Crawler started"

# Wait for crawler to complete
echo "Waiting for crawler to complete..."

while true; do
    STATUS=$(aws glue get-crawler --name covid-road-accident-curated-crawler \
        --query 'Crawler.State' --output text)
    if [ "$STATUS" == "READY" ]; then
        echo "  ✓ Crawler completed"
        break
    fi
    echo "  ... Status: $STATUS"
    sleep 10
done

echo ""
echo "============================================"
echo "Crawler complete! Tables available in Athena."
echo "============================================"
echo ""
echo "Check tables: aws glue get-tables --database-name covid-road-accident_db"
