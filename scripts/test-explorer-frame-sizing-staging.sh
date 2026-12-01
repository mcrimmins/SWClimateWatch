#!/usr/bin/env bash
# Cached standard staging render/publication. No observation refresh or production writes.
set -euo pipefail
umask 077
cd /home/crimmins/RProjects/SWClimateWatch-staging
set -a
source /home/crimmins/.config/swclimatewatch/staging.env
set +a
export TZ=America/Phoenix
export PATH="/usr/local/bin:/usr/lib/rstudio-server/bin/quarto/bin:/usr/bin:/bin:$PATH"
test "$SWC_S3_DESTINATION" = s3://cales-climate-reports/climate/watch-staging/
test "$SWC_PRODUCTION_STATE_DIR" = /home/crimmins/.local/state/swclimatewatch-staging
test "$SWC_STREAMFLOW_NETWORK" = expanded42
for name in SWC_DAILY_CONNECTED SWC_STREAMFLOW SWC_STREAMFLOW_FLOOD SWC_WILDFIRE SWC_NWS_HAZARDS SWC_STORM_REPORTS; do
 [[ "${!name:-}" == true ]] || { echo "STOP: accepted staging configuration requires $name=true"; exit 1; }
done
mkdir -p "$SWC_PRODUCTION_STATE_DIR/logs"
exec 9>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 9 || { echo 'STOP: another staging job is running.'; exit 1; }
log="$SWC_PRODUCTION_STATE_DIR/logs/event-frame-sizing-$(date +%Y%m%dT%H%M%S).log"
exec > >(tee -a "$log") 2>&1
echo "Log: $log"
git rev-parse HEAD
Rscript scripts/test-explorer-frame-sizing.R
Rscript -e 'source("R/streamflow-daily.R"); p<-streamflow_verify_snapshot(file.path(streamflow_daily_root(),"release")); stopifnot(length(p$gauges)==42L)'
run_date=$(Rscript -e 'x<-read.csv("data/diagnostics/streamflow-flood-daily/workflow-status.csv"); stopifnot(nrow(x)==1L,x$status=="READY",x$gauges==42L); cat(x$run_date)')
before=$(mktemp "$SWC_PRODUCTION_STATE_DIR/frame-sizing-sources.XXXXXX")
trap 'rm -f -- "$before"' EXIT
sha256sum data/diagnostics/streamflow-daily/release/snapshot-seal.json data/diagnostics/streamflow-flood-daily/release/release.json site/daily-explorer/archive/wy2025/wy2025-release.json site/daily-explorer/archive/wy2026/wy2026-release.json > "$before"
export SWC_EXPLORER_FRAME_SIZING_CHECK=true
Rscript scripts/publish-site-s3.R
sha256sum -c "$before"
Rscript scripts/check-explorer-frame-sizing.R
Rscript scripts/check-streamflow-daily.R --run-date "$run_date"
Rscript scripts/check-streamflow-flood-daily.R --run-date "$run_date"
Rscript scripts/check-streamflow-expansion-daily.R --run-date "$run_date"
echo 'PASS: grey-box sizing fixes published to standard staging; accepted 42-gauge sources and both archives retained.'
echo 'No new observations requested. Production was not changed.'
echo 'Review: https://cales.arizona.edu/climate/watch-staging/pages/daily-explorer.html'
