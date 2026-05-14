# QuickSight Dashboard Configuration

## Data Source Setup

### Option 1: Connect via Athena (Recommended)
1. Open QuickSight → Datasets → New Dataset → Athena
2. Data source name: `covid-accident-athena`
3. Workgroup: `covid-road-accident-workgroup-dev`
4. Database: `covid-road-accident_db`
5. Table: `joined_data`
6. Import to SPICE (for faster performance)

### Option 2: Connect via S3 Manifest
1. Open QuickSight → Datasets → New Dataset → S3
2. Upload `quicksight/manifest.json`
3. Data source name: `covid-accident-s3-direct`

### Required QuickSight Permissions
QuickSight needs access to:
- S3 buckets (data lake + Athena results)
- Athena workgroup
- Glue Data Catalog

Configure in: QuickSight → Manage QuickSight → Security & Permissions → QuickSight access to AWS services

---

## SPICE Dataset Configuration

### Calculated Fields

```
# Accident Change from Pre-COVID Baseline
accident_pct_change = (accident_count - 138) / 138 * 100
# Note: Replace 138 with actual pre-COVID national daily average

# Is Lockdown Period
is_lockdown = ifelse(covid_period = "lockdown", "Yes", "No")

# Severity Category
severity_category = ifelse(
  avg_severity >= 3, "Severe",
  ifelse(avg_severity >= 2, "Moderate", "Minor")
)

# COVID Wave Label
covid_wave_label = ifelse(
  covid_period = "pre_covid", "Pre-COVID",
  ifelse(covid_period = "lockdown", "Lockdown (Mar-May 2020)",
  ifelse(covid_period = "partial_reopening", "Reopening (Jun-Nov 2020)",
  ifelse(covid_period = "vaccination_rollout", "Vaccination (Dec 2020-May 2021)",
  ifelse(covid_period = "delta_wave", "Delta Wave (Jun-Dec 2021)",
  ifelse(covid_period = "omicron_wave", "Omicron Wave (Jan-May 2022)",
  "Endemic Phase (Jun 2022+)"))))))

# Quarter
quarter = concat("Q", toString(ceil(month / 3)))

# Weekend Flag
is_weekend = ifelse(day_of_week >= 5, "Weekend", "Weekday")
```

### Filters (Parameters)

| Parameter | Type | Values |
|-----------|------|--------|
| State | Multi-select dropdown | All 50 states + DC |
| COVID Period | Multi-select dropdown | pre_covid, lockdown, partial_reopening, vaccination_rollout, delta_wave, omicron_wave, endemic_phase |
| Year | Range slider | 2019 – 2023 |
| Severity | Multi-select | 1, 2, 3, 4 |
| COVID Severity Tier | Multi-select | low, moderate, high, critical |

---

## Dashboard Sheets

### Sheet 1: Executive Summary

| Visual | Type | Fields | Notes |
|--------|------|--------|-------|
| Total Accidents | KPI | SUM(accident_count) | Compare to previous period |
| Lockdown Reduction % | KPI | Calculated field | Pre-COVID avg vs lockdown avg |
| Peak Reduction Month | KPI | MIN(accident_count) grouped by month | Show the month |
| Monthly Trend | Line chart | X: accident_date (month), Y: SUM(accident_count) | Add reference line at lockdown start |
| State Map | Filled map | Geo: state, Value: SUM(accident_count), Color: pct_change | Use diverging color scale |
| COVID Period Breakdown | Donut chart | Group: covid_period, Value: SUM(accident_count) | |

### Sheet 2: State-Level Analysis

| Visual | Type | Fields | Notes |
|--------|------|--------|-------|
| Top States Bar | Horizontal bar | Category: state, Value: pct_reduction | Sort descending, top 10 |
| State Comparison Table | Pivot table | Rows: state, Columns: covid_period, Values: AVG(accident_count) | Conditional formatting |
| Scatter: COVID vs Accidents | Scatter plot | X: new_cases_7day_avg, Y: accident_count, Group: state | Add trend line |
| State Selector | Filter control | state parameter | Linked to all visuals |

### Sheet 3: Temporal Patterns

| Visual | Type | Fields | Notes |
|--------|------|--------|-------|
| Hour Heatmap | Heat map | X: accident_hour, Y: day_of_week, Value: accident_count | Filter by covid_period |
| Weekday vs Weekend | Grouped bar | Group: is_weekend, Category: covid_period, Value: AVG(accident_count) | |
| Dual-Axis Trend | Combo chart | Bar: accident_count, Line: new_cases_7day_avg, X: date (week) | Two Y-axes |
| Severity Distribution | Stacked bar | Category: covid_severity_tier, Value: accident_count, Group: severity_category | |

### Sheet 4: Recovery Analysis

| Visual | Type | Fields | Notes |
|--------|------|--------|-------|
| Recovery Timeline | Line chart | X: accident_date (month), Y: accidents_30day_avg, Group: state | Add pre-COVID baseline |
| Time to Recovery | Table | Columns: state, months_to_recover, recovery_date | Calculated in Athena |
| YoY Change | Waterfall | Category: month, Value: accident_count_yoy | Show monthly deltas |

---

## Theme & Styling

### Color Palette
```json
{
  "pre_covid": "#4472C4",
  "lockdown": "#ED7D31",
  "partial_reopening": "#A5A5A5",
  "vaccination_rollout": "#70AD47",
  "delta_wave": "#FFC000",
  "omicron_wave": "#5B9BD5",
  "endemic_phase": "#264478"
}
```

### QuickSight Theme Settings
- Font: Amazon Ember (default) or Segoe UI
- Background: #FAFAFA
- Panel background: #FFFFFF
- Border: #E5E7EB
- Title size: 16px bold
- Subtitle: 12px regular, #666666

---

## Publishing & Sharing

### Create Dashboard from Analysis
1. Build all sheets in a QuickSight Analysis
2. Click "Share" → "Publish Dashboard"
3. Name: `COVID x Road Accident Analysis`
4. Enable: "Allow ad hoc filtering" and "Allow CSV download"

### Sharing Options
- **Direct link:** Share with specific QuickSight users
- **Embedded:** Generate embed URL for a portfolio website
- **Public:** Enable public sharing (requires Enterprise edition)
- **Screenshot:** Export each sheet as PNG for GitHub README

### Embedding in Portfolio Website
```javascript
// QuickSight embedding SDK
const { createEmbeddingContext } = require('amazon-quicksight-embedding-sdk');

const embeddingContext = await createEmbeddingContext();
const dashboard = await embeddingContext.embedDashboard({
  url: '<YOUR_EMBED_URL>',
  container: '#dashboard-container',
  height: '700px',
  width: '100%'
});
```

---

## Refresh Schedule

Configure SPICE refresh in QuickSight:
- Schedule: Daily at 6:00 AM UTC (after Glue pipeline completes)
- Full refresh (not incremental — dataset is manageable size)
- Alert on failure: Yes
