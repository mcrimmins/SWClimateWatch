#!/usr/bin/env bash
# Publish from production's own cached snapshot; no daily source refresh.
set -euo pipefail
umask 077
cd /home/crimmins/RProjects/SWClimateWatch
config=/home/crimmins/.config/swclimatewatch/production.env
set -a
source "$config"
set +a
export TZ=America/Phoenix
export PATH="/usr/local/bin:/usr/lib/rstudio-server/bin/quarto/bin:/usr/bin:/bin:$PATH"
test "$SWC_S3_DESTINATION" = s3://cales-climate-reports/climate/watch/
test "$SWC_PRODUCTION_STATE_DIR" = /home/crimmins/.local/state/swclimatewatch
case "${SWC_STATION_HISTORY:-false}" in
  true|1|yes) ;;
  *) echo 'STOP: the existing station-history daily setting must remain enabled.'; exit 1 ;;
esac
exec 9>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 9 || { echo 'STOP: production is running. Retry after it finishes.'; exit 1; }
exec 8>/home/crimmins/.local/state/swclimatewatch-staging/daily.lock
flock -n 8 || { echo 'STOP: staging is running. Retry after it finishes.'; exit 1; }
mkdir -p "$SWC_PRODUCTION_STATE_DIR/logs"
log="$SWC_PRODUCTION_STATE_DIR/logs/station-presets-production-$(date +%Y%m%dT%H%M%S).log"
exec > >(tee -a "$log") 2>&1
echo "Log: $log"
echo "Commit: $(git rev-parse HEAD)"
stage=/home/crimmins/RProjects/SWClimateWatch-staging
staging_head=$(git -C "$stage" rev-parse HEAD)
staging_config=$(sha256sum /home/crimmins/.config/swclimatewatch/staging.env)
production_config=$(sha256sum "$config")
git merge-base --is-ancestor "$staging_head" HEAD
# Only the promotion wrapper, verification helpers and documentation may differ.
Rscript -e 'allowed<-readLines("scripts/station-summary-presets-production-files.txt"); changed<-system2("git",c("diff","--name-only",commandArgs(TRUE)[1],"HEAD"),stdout=TRUE); stopifnot(is.null(attr(changed,"status")),all(changed %in% allowed))' "$staging_head"
(
  cd "$stage"
  set -a
  source /home/crimmins/.config/swclimatewatch/staging.env
  set +a
  test "$SWC_S3_DESTINATION" = s3://cales-climate-reports/climate/watch-staging/
  test "${SWC_STATION_SUMMARY_PRESETS:-}" = true
  accepted_date=$(Rscript -e 'cat(readRDS("data/diagnostics/station-summary-presets-daily/staging-publication.rds")$publication_date)')
  Rscript scripts/check-station-summary-presets-daily.R "$accepted_date"
  Rscript -e 'source("scripts/find-streamflow-test-node.R"); stopifnot(system2(find_streamflow_test_node(),c("scripts/test-station-summary-presets-pilot.cjs","site/_site/stations"))==0L)'
)
archives=$(mktemp "$SWC_PRODUCTION_STATE_DIR/station-presets-archives.XXXXXX")
started=$(mktemp "$SWC_PRODUCTION_STATE_DIR/station-presets-start.XXXXXX")
next_config=""
remote_csv=""
trap 'rm -f -- "$archives" "$started"; if [[ -n "$next_config" ]]; then rm -f -- "$next_config"; fi; if [[ -n "$remote_csv" ]]; then rm -f -- "$remote_csv"; fi' EXIT
sha256sum site/daily-explorer/archive/wy2025/wy2025-release.json site/daily-explorer/archive/wy2026/wy2026-release.json site/_site/daily-explorer/archive/wy2025/wy2025-release.json site/_site/daily-explorer/archive/wy2026/wy2026-release.json > "$archives"
live_date=$(Rscript -e 'r<-read.csv("data/diagnostics/streamflow-flood-daily/workflow-status.csv");stopifnot(nrow(r)==1L);cat(r$run_date)')
Rscript scripts/check-streamflow-expansion-daily.R --run-date "$live_date"
Rscript scripts/check-wildfire-daily.R "$live_date"
Rscript scripts/test-station-summary-presets-production.R
export SWC_STATION_SUMMARY_PRESETS=true
Rscript scripts/prepare-station-summary-presets-production.R
Rscript -e 'source("scripts/find-streamflow-test-node.R"); stopifnot(system2(find_streamflow_test_node(),c("scripts/test-station-summary-presets-pilot.cjs","site/stations"))==0L)'
Rscript scripts/publish-site-s3.R
test data/diagnostics/station-summary-presets-daily/production-publication.rds -nt "$started"
Rscript scripts/check-station-summary-presets-daily.R "$(date +%F)"
Rscript -e 'source("scripts/find-streamflow-test-node.R"); stopifnot(system2(find_streamflow_test_node(),c("scripts/test-station-summary-presets-pilot.cjs","site/_site/stations"))==0L)'
Rscript scripts/check-regional-precipitation-daily.R "$(date +%F)"
Rscript scripts/check-home-impact-daily.R "$(date +%F)"
Rscript scripts/check-synopsis-impacts-daily.R "$(date +%F)"
remote_csv=$(mktemp "$SWC_PRODUCTION_STATE_DIR/station-presets-published.XXXXXX")
aws s3 cp "${SWC_S3_DESTINATION}stations/station-explorer-data.csv" "$remote_csv" --only-show-errors
cmp --silent "$remote_csv" site/_site/stations/station-explorer-data.csv
sha256sum -c "$archives"
test "$(git -C "$stage" rev-parse HEAD)" = "$staging_head"
test "$(sha256sum /home/crimmins/.config/swclimatewatch/staging.env)" = "$staging_config"
test "$(sha256sum "$config")" = "$production_config"
backup="${config}.before-station-presets-$(date +%Y%m%dT%H%M%S)"
cp -p -- "$config" "$backup"
chmod 600 "$backup"
next_config=$(mktemp "${config}.station-presets.XXXXXX")
cat "$config" > "$next_config"
printf '\n# Accepted station monsoon/water-year presets with reference reuse: %s\nexport SWC_STATION_SUMMARY_PRESETS=true\n' "$(git rev-parse HEAD)" >> "$next_config"
chmod 600 "$next_config"
mv -- "$next_config" "$config"
next_config=""
Rscript -e 'saveRDS(list(commit=system2("git",c("rev-parse","HEAD"),stdout=TRUE),promoted_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC")),"data/diagnostics/station-summary-presets-daily/production-promotion.rds")'
echo "PASS: production station presets published and automatic daily updates enabled. Configuration backup: $backup"
echo 'Next: verify the next scheduled run with bash scripts/check-station-summary-presets-production.sh'
