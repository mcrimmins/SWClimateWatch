#!/usr/bin/env bash
# Accepted staging seed -> production baseline -> full production daily refresh.
set -euo pipefail
umask 077
if [[ $# -ne 1 ]]; then echo "Usage: bash scripts/promote-streamflow-production.sh /path/to/swc-streamflow-production.tar.gz | --cached"; exit 2; fi
bundle=$1
cd /home/crimmins/RProjects/SWClimateWatch
config=/home/crimmins/.config/swclimatewatch/production.env
unset SWC_DAILY_CONNECTED_STAGING SWC_DAILY_WY2025_STAGING SWC_DAILY_ARCHIVE_STAGING SWC_NWS_HAZARDS_STAGING SWC_STORM_REPORTS_STAGING
set -a
source "$config"
set +a
export TZ=America/Phoenix
export PATH="/usr/local/bin:/usr/lib/rstudio-server/bin/quarto/bin:/usr/bin:/bin:$PATH"
test "$SWC_S3_DESTINATION" = "s3://cales-climate-reports/climate/watch/"
test "$SWC_PRODUCTION_STATE_DIR" = "/home/crimmins/.local/state/swclimatewatch"
mkdir -p "$SWC_PRODUCTION_STATE_DIR/logs"
log="$SWC_PRODUCTION_STATE_DIR/logs/streamflow-production-$(date +%Y%m%dT%H%M%S).log"
exec > >(tee -a "$log") 2>&1
echo "Log: $log"
echo "Production commit: $(git rev-parse HEAD)"
exec 8>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 8 || { echo "STOP: another production job is running."; exit 1; }
Rscript -e 'source("R/streamflow-production-release.R"); streamflow_production_guard(); source("R/daily-explorer-connected-publication.R"); connected_publication_guard(); source("scripts/find-streamflow-test-node.R"); print(find_streamflow_test_node())'
Rscript scripts/test-streamflow-flood-daily.R
Rscript scripts/test-streamflow-production.R
if [[ "$bundle" != --cached ]]; then
  Rscript scripts/import-streamflow-production.R "$bundle"
else
  Rscript -e 'source("R/streamflow-daily.R"); source("R/streamflow-flood-daily.R"); streamflow_verify_snapshot(file.path(streamflow_daily_root(),"release")); validate_flood_daily_release()'
fi
before=$(mktemp "$SWC_PRODUCTION_STATE_DIR/streamflow-production-archives.XXXXXX")
started=$(mktemp "$SWC_PRODUCTION_STATE_DIR/streamflow-production-start.XXXXXX")
config_tmp=""
trap 'rm -f -- "$before" "$started"; if [[ -n "$config_tmp" ]]; then rm -f -- "$config_tmp"; fi' EXIT
sha256sum site/daily-explorer/archive/wy2025/wy2025-release.json site/daily-explorer/archive/wy2026/wy2026-release.json > "$before"
backup="$SWC_PRODUCTION_STATE_DIR/production.env.before-streamflow-$(date +%Y%m%dT%H%M%S)-$$"
cp -p -- "$config" "$backup"
chmod 600 "$backup"
config_tmp=$(mktemp "${config}.streamflow.XXXXXX")
cat "$config" > "$config_tmp"
printf '\n# Accepted Streamflow and flood release: %s\nexport SWC_DAILY_CONNECTED=true\nexport SWC_STREAMFLOW=true\nexport SWC_STREAMFLOW_FLOOD=true\n' "$(git rev-parse HEAD)" >> "$config_tmp"
chmod 600 "$config_tmp"
mv -- "$config_tmp" "$config"
config_tmp=""
echo "Enabled persistent production daily flags; prior configuration saved at $backup"
flock -u 8
exec 8>&-
SWC_PRODUCTION_CONFIG="$config" bash scripts/run-production-daily.sh --check
SWC_PRODUCTION_CONFIG="$config" bash scripts/run-production-daily.sh
for report in data/diagnostics/streamflow-daily/workflow-status.csv data/diagnostics/streamflow-flood-daily/workflow-status.csv; do
  if ! test "$report" -nt "$started"; then
    echo "STOP: no new $report; the runner may have skipped because another job held the lock."
    exit 1
  fi
done
sha256sum -c "$before"
run_date=$(Rscript -e 'x<-read.csv("data/diagnostics/streamflow-flood-daily/workflow-status.csv"); stopifnot(nrow(x)==1L); cat(x$run_date)')
Rscript scripts/check-streamflow-daily.R --run-date "$run_date"
Rscript scripts/check-streamflow-flood-daily.R --run-date "$run_date"
echo "PASS: production Streamflow, flood context, automatic updates and both archive years validated."
echo "https://cales.arizona.edu/climate/watch/pages/daily-explorer.html"
