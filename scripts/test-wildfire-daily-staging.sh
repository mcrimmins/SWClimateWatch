#!/usr/bin/env bash
# Full staging daily run with process-only wildfire opt-in.
set -euo pipefail
umask 077
cd /home/crimmins/RProjects/SWClimateWatch-staging
config=/home/crimmins/.config/swclimatewatch/staging.env
set -a
source "$config"
set +a
export TZ=America/Phoenix
export PATH="/usr/local/bin:/usr/lib/rstudio-server/bin/quarto/bin:/usr/bin:/bin:$PATH"
test "$SWC_S3_DESTINATION" = 's3://cales-climate-reports/climate/watch-staging/'
test "$SWC_PRODUCTION_STATE_DIR" = '/home/crimmins/.local/state/swclimatewatch-staging'
Rscript scripts/test-wildfire-daily.R
Rscript scripts/test-wildfire-staging.R
trial_config=$(mktemp "$SWC_PRODUCTION_STATE_DIR/wildfire-daily-trial.XXXXXX")
trap 'rm -f -- "$trial_config"' EXIT
printf 'source %q\n' "$config" > "$trial_config"
printf '\nunset SWC_NWS_HAZARDS_STAGING SWC_STORM_REPORTS_STAGING SWC_DAILY_CONNECTED_STAGING SWC_DAILY_WY2025_STAGING SWC_DAILY_ARCHIVE_STAGING\nexport SWC_WILDFIRE=true\nexport SWC_DAILY_CONNECTED=true\nexport SWC_STREAMFLOW=true\nexport SWC_STREAMFLOW_FLOOD=true\nexport SWC_NWS_HAZARDS=true\nexport SWC_STORM_REPORTS=true\n' >> "$trial_config"
echo 'Run the complete daily workflow against staging, including incremental wildfire refresh.'
SWC_PRODUCTION_CONFIG="$trial_config" bash scripts/run-production-daily.sh --check
SWC_PRODUCTION_CONFIG="$trial_config" bash scripts/run-production-daily.sh
report=data/processed/wildfire-daily/workflow-status.csv
test "$report" -nt "$trial_config" || { echo 'STOP: no new wildfire report; another job may have held the staging lock.'; exit 1; }
set -a
source "$trial_config"
set +a
Rscript scripts/check-wildfire-daily.R
cat "$report"
echo 'PASS: full staging daily wildfire run and source/rendered standard Explorer checks completed.'
echo 'Review: https://cales.arizona.edu/climate/watch-staging/pages/daily-explorer.html'
echo 'Production and permanent environment files were not changed. The scheduled wildfire opt-in remains disabled.'
