#!/usr/bin/env bash
# Full standard staging publication, with the expanded roster confined to this run.
set -euo pipefail
umask 077
cd /home/crimmins/RProjects/SWClimateWatch-staging
config=/home/crimmins/.config/swclimatewatch/staging.env
key_config=/home/crimmins/.config/swclimatewatch/usgs.env
set -a
source "$config"
if [[ -f "$key_config" ]]; then source "$key_config"; fi
set +a
export TZ=America/Phoenix
export PATH="/usr/local/bin:/usr/lib/rstudio-server/bin/quarto/bin:/usr/bin:/bin:$PATH"
test "$SWC_S3_DESTINATION" = s3://cales-climate-reports/climate/watch-staging/
test "$SWC_PRODUCTION_STATE_DIR" = /home/crimmins/.local/state/swclimatewatch-staging
[[ -n "${USGS_API_KEY:-}" ]] || { echo "STOP: set USGS_API_KEY privately in $key_config or staging.env before the live 42-gauge run."; exit 1; }
mkdir -p "$SWC_PRODUCTION_STATE_DIR/logs"
log="$SWC_PRODUCTION_STATE_DIR/logs/streamflow-expansion-daily-$(date +%Y%m%dT%H%M%S).log"
exec > >(tee -a "$log") 2>&1
echo "Log: $log"
git rev-parse HEAD
exec 8>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 8 || { echo 'STOP: another staging job is running.'; exit 1; }
Rscript scripts/test-streamflow-expansion-daily.R
Rscript scripts/seed-streamflow-expansion-daily.R
trial_config=$(mktemp "$SWC_PRODUCTION_STATE_DIR/streamflow-expanded-daily.XXXXXX")
before=$(mktemp "$SWC_PRODUCTION_STATE_DIR/streamflow-expanded-archives.XXXXXX")
trap 'rm -f -- "$trial_config" "$before"' EXIT
run_date=$(date +%F)
sha256sum site/daily-explorer/archive/wy2025/wy2025-release.json site/daily-explorer/archive/wy2026/wy2026-release.json > "$before"
printf 'source %q\n' "$config" > "$trial_config"
if [[ -f "$key_config" ]]; then printf 'source %q\n' "$key_config" >> "$trial_config"; fi
printf '\nunset SWC_DAILY_CONNECTED_STAGING SWC_DAILY_WY2025_STAGING SWC_DAILY_ARCHIVE_STAGING SWC_NWS_HAZARDS_STAGING SWC_STORM_REPORTS_STAGING\nexport SWC_DAILY_CONNECTED=true\nexport SWC_STREAMFLOW=true\nexport SWC_STREAMFLOW_FLOOD=true\nexport SWC_STREAMFLOW_NETWORK=expanded42\n' >> "$trial_config"
# The regular runner owns its lock. Release setup lock before invoking it.
flock -u 8
exec 8>&-
SWC_PRODUCTION_CONFIG="$trial_config" bash scripts/run-production-daily.sh --check
SWC_PRODUCTION_CONFIG="$trial_config" bash scripts/run-production-daily.sh
exec 8>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 8 || { echo 'STOP: another staging job started before verification; rerun dated checks before enabling the roster.'; exit 1; }
test data/diagnostics/streamflow-daily/workflow-status.csv -nt "$trial_config" || { echo 'STOP: no fresh flow status; the daily runner may have skipped a locked job.'; exit 1; }
sha256sum -c "$before"
set -a
source "$trial_config"
set +a
Rscript scripts/check-streamflow-daily.R --run-date "$run_date"
Rscript scripts/check-streamflow-flood-daily.R --run-date "$run_date"
Rscript scripts/check-streamflow-expansion-daily.R --run-date "$run_date"
backup="${config}.before-streamflow42-$(date +%Y%m%dT%H%M%S)"
cp "$config" "$backup"
chmod 600 "$backup"
next_config=$(mktemp "${config}.streamflow42.XXXXXX")
awk '!/^(export[[:space:]]+)?SWC_(STREAMFLOW_NETWORK|STREAMFLOW|STREAMFLOW_FLOOD|DAILY_CONNECTED)=/' "$config" > "$next_config"
printf '\n# Verified expanded Streamflow daily run %s\nunset SWC_DAILY_CONNECTED_STAGING SWC_DAILY_WY2025_STAGING SWC_DAILY_ARCHIVE_STAGING SWC_NWS_HAZARDS_STAGING SWC_STORM_REPORTS_STAGING\nexport SWC_DAILY_CONNECTED=true\nexport SWC_STREAMFLOW=true\nexport SWC_STREAMFLOW_FLOOD=true\nexport SWC_STREAMFLOW_NETWORK=expanded42\n' "$run_date" >> "$next_config"
if [[ -f "$key_config" ]]; then printf 'source %q\n' "$key_config" >> "$next_config"; fi
chmod 600 "$next_config"
mv "$next_config" "$config"
echo 'PASS: standard staging Explorer and full daily 42-gauge refresh, flood context, timeline populations and both archive years.'
echo "Staging roster enabled for subsequent runs; configuration backup: $backup"
echo 'Production checkout, production settings and production publication were not changed.'
echo 'Review: https://cales.arizona.edu/climate/watch-staging/daily-explorer/'
