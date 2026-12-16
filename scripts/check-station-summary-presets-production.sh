#!/usr/bin/env bash
# Read-only completed-run verification; no source refresh or publication.
set -euo pipefail
cd /home/crimmins/RProjects/SWClimateWatch
set -a
source /home/crimmins/.config/swclimatewatch/production.env
set +a
export TZ=America/Phoenix
export PATH="/usr/local/bin:/usr/lib/rstudio-server/bin/quarto/bin:/usr/bin:/bin:$PATH"
test "$SWC_S3_DESTINATION" = s3://cales-climate-reports/climate/watch/
test "$SWC_PRODUCTION_STATE_DIR" = /home/crimmins/.local/state/swclimatewatch
test "${SWC_STATION_SUMMARY_PRESETS:-}" = true
exec 9>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 9 || { echo 'STOP: production is running. Retry after it finishes.'; exit 1; }
run_date="${1:-$(date +%F)}"
Rscript scripts/check-station-summary-presets-scheduled.R "$run_date"
Rscript -e 'source("scripts/find-streamflow-test-node.R"); stopifnot(system2(find_streamflow_test_node(),c("scripts/test-station-summary-presets-pilot.cjs","site/_site/stations"))==0L)'
Rscript scripts/check-regional-precipitation-daily.R "$run_date"
Rscript scripts/check-home-impact-daily.R "$run_date"
Rscript scripts/check-synopsis-impacts-daily.R "$run_date"
Rscript scripts/check-streamflow-expansion-daily.R --run-date "$run_date"
Rscript scripts/check-wildfire-daily.R "$run_date"
remote_csv=$(mktemp "$SWC_PRODUCTION_STATE_DIR/station-presets-check.XXXXXX")
trap 'rm -f -- "$remote_csv"' EXIT
aws s3 cp "${SWC_S3_DESTINATION}stations/station-explorer-data.csv" "$remote_csv" --only-show-errors
cmp --silent "$remote_csv" site/_site/stations/station-explorer-data.csv
echo 'PASS: scheduled production station presets, browser/CSV exports, published station rows and existing daily releases verified.'
