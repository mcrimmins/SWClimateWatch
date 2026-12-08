#!/usr/bin/env bash
set -euo pipefail
umask 077
if [[ $# -ne 1 ]]; then echo "Usage: bash scripts/test-streamflow-flood-staging.sh /path/to/swc-streamflow-flood-seed.tar.gz | --cached"; exit 2; fi
bundle=$1
cd /home/crimmins/RProjects/SWClimateWatch-staging
config=/home/crimmins/.config/swclimatewatch/staging.env
set -a
source "$config"
set +a
export TZ=America/Phoenix
export PATH="/usr/local/bin:/usr/lib/rstudio-server/bin/quarto/bin:/usr/bin:/bin:$PATH"
test "$SWC_S3_DESTINATION" = "s3://cales-climate-reports/climate/watch-staging/"
test "$SWC_PRODUCTION_STATE_DIR" = "/home/crimmins/.local/state/swclimatewatch-staging"
unset SWC_DAILY_CONNECTED_STAGING SWC_DAILY_WY2025_STAGING SWC_DAILY_ARCHIVE_STAGING SWC_NWS_HAZARDS_STAGING SWC_STORM_REPORTS_STAGING
export SWC_STREAMFLOW=true SWC_STREAMFLOW_FLOOD=true SWC_DAILY_CONNECTED=true
mkdir -p "$SWC_PRODUCTION_STATE_DIR/logs"
log="$SWC_PRODUCTION_STATE_DIR/logs/streamflow-flood-staging-$(date +%Y%m%dT%H%M%S).log"
exec > >(tee -a "$log") 2>&1
echo "Log: $log"
git rev-parse HEAD
exec 8>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 8 || { echo "STOP: another staging job is running."; exit 1; }
test -f data/diagnostics/streamflow-daily/release/streamflow-data.json
if [[ "$bundle" != --cached ]]; then Rscript scripts/import-streamflow-flood-staging.R "$bundle"; fi
Rscript scripts/test-streamflow-flood-daily.R
trial_config=$(mktemp "$SWC_PRODUCTION_STATE_DIR/streamflow-flood-trial.XXXXXX")
before=$(mktemp "$SWC_PRODUCTION_STATE_DIR/streamflow-flood-archives.XXXXXX")
trap 'rm -f -- "$trial_config" "$before"' EXIT
sha256sum site/daily-explorer/archive/wy2025/wy2025-release.json site/daily-explorer/archive/wy2026/wy2026-release.json > "$before"
printf 'source %q\n' "$config" > "$trial_config"
printf '\nunset SWC_DAILY_CONNECTED_STAGING SWC_DAILY_WY2025_STAGING SWC_DAILY_ARCHIVE_STAGING SWC_NWS_HAZARDS_STAGING SWC_STORM_REPORTS_STAGING\nexport SWC_DAILY_CONNECTED=true\nexport SWC_STREAMFLOW=true\nexport SWC_STREAMFLOW_FLOOD=true\n' >> "$trial_config"
flock -u 8
exec 8>&-
echo "Run the complete daily workflow on staging with combined Streamflow and flood context."
SWC_PRODUCTION_CONFIG="$trial_config" bash scripts/run-production-daily.sh --check
SWC_PRODUCTION_CONFIG="$trial_config" bash scripts/run-production-daily.sh
if ! test data/diagnostics/streamflow-flood-daily/workflow-status.csv -nt "$trial_config"; then
  echo "STOP: no new flood workflow report; the daily job may have skipped because another job held the lock."
  exit 1
fi
sha256sum -c "$before"
Rscript scripts/check-streamflow-daily.R
Rscript scripts/check-streamflow-flood-daily.R
echo "PASS: combined standard Explorer, Streamflow/flood daily refresh and both archive years validated on staging."
echo "Review: https://cales.arizona.edu/climate/watch-staging/pages/daily-explorer.html"
echo "Production and permanent configuration files were not changed."
