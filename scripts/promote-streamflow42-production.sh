#!/usr/bin/env bash
set -euo pipefail
umask 077
[[ $# == 1 ]] || { echo "Usage: bash scripts/promote-streamflow42-production.sh /path/to/swc-streamflow-production.tar.gz"; exit 2; }
bundle=$1
cd /home/crimmins/RProjects/SWClimateWatch
config=/home/crimmins/.config/swclimatewatch/production.env
set -a
source "$config"
if [[ -r /home/crimmins/.config/swclimatewatch/usgs.env ]]; then source /home/crimmins/.config/swclimatewatch/usgs.env; fi
set +a
export TZ=America/Phoenix
export PATH="/usr/local/bin:/usr/lib/rstudio-server/bin/quarto/bin:/usr/bin:/bin:$PATH"
test "$SWC_S3_DESTINATION" = s3://cales-climate-reports/climate/watch/
test "$SWC_PRODUCTION_STATE_DIR" = /home/crimmins/.local/state/swclimatewatch
[[ -n ${USGS_API_KEY:-} ]] || { echo "STOP: load USGS_API_KEY from the private VM configuration."; exit 1; }
mkdir -p "$SWC_PRODUCTION_STATE_DIR/logs"
log="$SWC_PRODUCTION_STATE_DIR/logs/streamflow42-production-$(date +%Y%m%dT%H%M%S).log"
exec > >(tee -a "$log") 2>&1
echo "Log: $log"
echo "Commit: $(git rev-parse HEAD)"
exec 8>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 8 || { echo "STOP: another production job is running."; exit 1; }
source scripts/streamflow-expansion-settings.sh
settings=$(mktemp "$SWC_PRODUCTION_STATE_DIR/streamflow42-settings.XXXXXX")
before=$(mktemp "$SWC_PRODUCTION_STATE_DIR/streamflow42-archives.XXXXXX")
started=$(mktemp "$SWC_PRODUCTION_STATE_DIR/streamflow42-start.XXXXXX")
config_tmp=""
trap 'rm -f -- "$settings" "$before" "$started"; if [[ -n "$config_tmp" ]]; then rm -f -- "$config_tmp"; fi' EXIT
swc_streamflow_expansion_settings > "$settings"
source "$settings"
Rscript -e 'source("R/streamflow-production-release.R"); streamflow_production_guard(); source("scripts/find-streamflow-test-node.R"); print(find_streamflow_test_node())'
Rscript scripts/test-streamflow42-production.R
Rscript -e 'source("R/streamflow-expansion-production.R"); prime_streamflow_expansion_production(commandArgs(TRUE)[1])' "$bundle"
sha256sum site/daily-explorer/archive/wy2025/wy2025-release.json site/daily-explorer/archive/wy2026/wy2026-release.json > "$before"
backup="$SWC_PRODUCTION_STATE_DIR/production.env.before-streamflow42-$(date +%Y%m%dT%H%M%S)-$$"
cp -p -- "$config" "$backup"
chmod 600 "$backup"
config_tmp=$(mktemp "${config}.streamflow42.XXXXXX")
cat "$config" > "$config_tmp"
printf '\n# Accepted 42-gauge Explorer release: %s\n' "$(git rev-parse HEAD)" >> "$config_tmp"
cat "$settings" >> "$config_tmp"
if [[ -r /home/crimmins/.config/swclimatewatch/usgs.env ]]; then
  printf '\nset -a\nsource /home/crimmins/.config/swclimatewatch/usgs.env\nset +a\n' >> "$config_tmp"
fi
chmod 600 "$config_tmp"
mv -- "$config_tmp" "$config"
config_tmp=""
echo "Persistent 42-gauge daily settings enabled; backup: $backup"
# One complete daily build. The common deploy path checks the accepted sizing
# assets and recomputes 42-gauge timeline counts BEFORE any upload.
export SWC_EXPLORER_FRAME_SIZING_CHECK=true
flock -u 8
exec 8>&-
SWC_PRODUCTION_CONFIG="$config" bash scripts/run-production-daily.sh --check
SWC_PRODUCTION_CONFIG="$config" bash scripts/run-production-daily.sh
exec 8>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 8 || { echo "STOP: another job began; rerun read-only verification when it finishes."; exit 1; }
for report in data/diagnostics/streamflow-daily/workflow-status.csv data/diagnostics/streamflow-flood-daily/workflow-status.csv; do
  test "$report" -nt "$started" || { echo "STOP: daily runner did not produce a new $report"; exit 1; }
done
sha256sum -c "$before"
run_date=$(Rscript -e 'x<-read.csv("data/diagnostics/streamflow-flood-daily/workflow-status.csv"); stopifnot(nrow(x)==1); cat(x$run_date)')
Rscript scripts/check-streamflow-daily.R --run-date "$run_date"
Rscript scripts/check-streamflow-flood-daily.R --run-date "$run_date"
Rscript scripts/check-streamflow-expansion-daily.R --run-date "$run_date"
Rscript scripts/check-explorer-frame-sizing.R
Rscript scripts/check-wildfire-daily.R "$run_date"
echo "PASS: 42-gauge production publication, automatic updates, grey-box fixes and both archives verified."
