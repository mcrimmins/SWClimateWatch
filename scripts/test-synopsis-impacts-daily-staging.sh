#!/usr/bin/env bash
# Full standard staging daily cycle; only staging receives the new opt-in.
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
[[ -n "${USGS_API_KEY:-}" ]] || { echo 'STOP: configure the existing private USGS key for the 42-gauge daily run.'; exit 1; }
mkdir -p "$SWC_PRODUCTION_STATE_DIR/logs"
log="$SWC_PRODUCTION_STATE_DIR/logs/synopsis-impacts-daily-$(date +%Y%m%dT%H%M%S).log"
exec > >(tee -a "$log") 2>&1
echo "Log: $log"
echo "Commit: $(git rev-parse HEAD)"
production_head=$(git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD)
production_config=$(sha256sum /home/crimmins/.config/swclimatewatch/production.env)
staging_config=$(sha256sum "$config")
exec 8>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 8 || { echo 'STOP: another staging job is running.'; exit 1; }
Rscript scripts/test-synopsis-impacts-daily.R
trial_config=$(mktemp "$SWC_PRODUCTION_STATE_DIR/synopsis-daily-trial.XXXXXX")
archives=$(mktemp "$SWC_PRODUCTION_STATE_DIR/synopsis-daily-archives.XXXXXX")
trap 'rm -f -- "$trial_config" "$archives"' EXIT
sha256sum site/daily-explorer/archive/wy2025/wy2025-release.json site/daily-explorer/archive/wy2026/wy2026-release.json site/_site/daily-explorer/archive/wy2025/wy2025-release.json site/_site/daily-explorer/archive/wy2026/wy2026-release.json > "$archives"
printf 'source %q\n' "$config" > "$trial_config"
if [[ -f "$key_config" ]]; then printf 'source %q\n' "$key_config" >> "$trial_config"; fi
source scripts/streamflow-expansion-settings.sh
swc_streamflow_expansion_settings >> "$trial_config"
printf '\nexport SWC_SYNOPSIS_IMPACTS=true\n' >> "$trial_config"
data_run_date=$(date +%F)
# The normal runner acquires its own staging daily lock.
flock -u 8
exec 8>&-
SWC_PRODUCTION_CONFIG="$trial_config" bash scripts/run-production-daily.sh --check
SWC_PRODUCTION_CONFIG="$trial_config" bash scripts/run-production-daily.sh
exec 8>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 8 || { echo 'STOP: another staging job started before final verification.'; exit 1; }
set -a
source "$trial_config"
set +a
pending=$(Rscript -e 'source("R/conditions-synopsis-site.R"); cat(synopsis_publication_paths(Sys.getenv("SWC_S3_DESTINATION"))$pending)')
test "$pending" -nt "$trial_config" || { echo 'STOP: no fresh synopsis staging record; the runner may have skipped a locked job.'; exit 1; }
Rscript scripts/check-synopsis-impacts-daily.R "$(date +%F)"
Rscript scripts/check-streamflow-expansion-daily.R --run-date "$data_run_date"
Rscript scripts/check-wildfire-daily.R "$data_run_date"
sha256sum -c "$archives"
test "$(git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD)" = "$production_head"
test "$(sha256sum /home/crimmins/.config/swclimatewatch/production.env)" = "$production_config"
test "$(sha256sum "$config")" = "$staging_config" || { echo 'STOP: staging settings changed during the trial; no automatic configuration update.'; exit 1; }
# Retain the successful opt-in for subsequent STAGING daily updates only.
backup="${config}.before-synopsis-impacts-$(date +%Y%m%dT%H%M%S)"
cp "$config" "$backup"
chmod 600 "$backup"
next_config=$(mktemp "${config}.synopsis.XXXXXX")
awk '!/^(export[[:space:]]+)?SWC_SYNOPSIS_IMPACTS=/' "$config" > "$next_config"
printf '\n# Accepted synopsis impacts/history staging daily run\nexport SWC_SYNOPSIS_IMPACTS=true\n' >> "$next_config"
chmod 600 "$next_config"
mv "$next_config" "$config"
echo "PASS: standard synopsis impacts and success-only publication history passed the full staging daily run; staging opt-in saved. Backup: $backup"
echo 'Production checkout, settings and publication remain unchanged.'
echo 'Review: https://cales.arizona.edu/climate/watch-staging/pages/synopsis.html'
