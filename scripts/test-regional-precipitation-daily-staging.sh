#!/usr/bin/env bash
# Full staging daily run. Production is never selected or modified.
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
[[ -n "${USGS_API_KEY:-}" ]] || { echo 'STOP: the existing private USGS key is needed for the full daily run.'; exit 1; }
mkdir -p "$SWC_PRODUCTION_STATE_DIR/logs"
log="$SWC_PRODUCTION_STATE_DIR/logs/regional-precipitation-daily-$(date +%Y%m%dT%H%M%S).log"
exec > >(tee -a "$log") 2>&1
echo "Log: $log"
echo "Commit: $(git rev-parse HEAD)"
production_head=$(git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD)
production_config=$(sha256sum /home/crimmins/.config/swclimatewatch/production.env)
staging_config=$(sha256sum "$config")
exec 8>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 8 || { echo 'STOP: another staging job is running.'; exit 1; }
Rscript scripts/test-regional-precipitation-daily.R
trial_config=$(mktemp "$SWC_PRODUCTION_STATE_DIR/regional-precipitation-daily.XXXXXX")
archives=$(mktemp "$SWC_PRODUCTION_STATE_DIR/regional-precipitation-archives.XXXXXX")
next_config=""
trap 'rm -f -- "$trial_config" "$archives"; if [[ -n "$next_config" ]]; then rm -f -- "$next_config"; fi' EXIT
sha256sum site/daily-explorer/archive/wy2025/wy2025-release.json site/daily-explorer/archive/wy2026/wy2026-release.json site/_site/daily-explorer/archive/wy2025/wy2025-release.json site/_site/daily-explorer/archive/wy2026/wy2026-release.json > "$archives"
printf 'source %q\n' "$config" > "$trial_config"
if [[ -f "$key_config" ]]; then printf 'source %q\n' "$key_config" >> "$trial_config"; fi
source scripts/streamflow-expansion-settings.sh
swc_streamflow_expansion_settings >> "$trial_config"
printf '\nexport SWC_SYNOPSIS_IMPACTS=true\nexport SWC_HOME_IMPACTS=true\nexport SWC_REGIONAL_PRECIPITATION=true\n' >> "$trial_config"
run_date=$(date +%F)
flock -u 8
exec 8>&-
SWC_PRODUCTION_CONFIG="$trial_config" bash scripts/run-production-daily.sh --check
SWC_PRODUCTION_CONFIG="$trial_config" bash scripts/run-production-daily.sh
exec 8>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 8 || { echo 'STOP: another staging job began before verification.'; exit 1; }
set -a
source "$trial_config"
set +a
pending=$(Rscript -e 'source("R/regional-precipitation-daily.R"); cat(regional_daily_paths(Sys.getenv("SWC_S3_DESTINATION"))$pending)')
test "$pending" -nt "$trial_config" || { echo 'STOP: no fresh regional precipitation staging record; the daily runner may have skipped a locked job.'; exit 1; }
Rscript scripts/check-regional-precipitation-daily.R "$(date +%F)"
Rscript scripts/check-home-impact-daily.R "$(date +%F)"
Rscript scripts/check-synopsis-impacts-daily.R "$(date +%F)"
Rscript scripts/check-streamflow-expansion-daily.R --run-date "$run_date"
Rscript scripts/check-wildfire-daily.R "$run_date"
sha256sum -c "$archives"
test "$(git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD)" = "$production_head"
test "$(sha256sum /home/crimmins/.config/swclimatewatch/production.env)" = "$production_config"
test "$(sha256sum "$config")" = "$staging_config" || { echo 'STOP: staging settings changed during the run.'; exit 1; }
backup="${config}.before-regional-precipitation-$(date +%Y%m%dT%H%M%S)"
cp -p -- "$config" "$backup"
chmod 600 "$backup"
next_config=$(mktemp "${config}.regional-precipitation.XXXXXX")
cat "$config" > "$next_config"
printf '\n# Accepted regional precipitation Home and daily staging run\nexport SWC_REGIONAL_PRECIPITATION=true\n' >> "$next_config"
chmod 600 "$next_config"
mv -- "$next_config" "$config"
next_config=""
echo "PASS: full staging daily regional precipitation, Home impacts, synopsis, 42 gauges, wildfire and both archives verified. Backup: $backup"
echo 'Automatic regional precipitation updates enabled on staging only; production unchanged.'
echo 'Review: https://cales.arizona.edu/climate/watch-staging/'
