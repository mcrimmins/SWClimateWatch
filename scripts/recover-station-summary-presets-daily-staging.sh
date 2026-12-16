#!/usr/bin/env bash
# Recover the completed daily run with cached site-only publication.
set -euo pipefail
umask 077
cd /home/crimmins/RProjects/SWClimateWatch-staging
run_date="${1:?Pass the completed daily run date, e.g. 2026-12-15}"
[[ "$run_date" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]
config=/home/crimmins/.config/swclimatewatch/staging.env
set -a
source "$config"
set +a
export TZ=America/Phoenix
export PATH="/usr/local/bin:/usr/lib/rstudio-server/bin/quarto/bin:/usr/bin:/bin:$PATH"
test "$SWC_S3_DESTINATION" = s3://cales-climate-reports/climate/watch-staging/
test "$SWC_PRODUCTION_STATE_DIR" = /home/crimmins/.local/state/swclimatewatch-staging
exec 9>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 9 || { echo 'STOP: staging is running; wait and retry.'; exit 1; }
mkdir -p "$SWC_PRODUCTION_STATE_DIR/logs"
log="$SWC_PRODUCTION_STATE_DIR/logs/station-presets-recovery-$(date +%Y%m%dT%H%M%S).log"
exec > >(tee -a "$log") 2>&1
echo "Log: $log"
echo "Commit: $(git rev-parse HEAD)"
production_head=$(git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD)
production_config=$(sha256sum /home/crimmins/.config/swclimatewatch/production.env)
staging_config=$(sha256sum "$config")
trial_config=$(mktemp "$SWC_PRODUCTION_STATE_DIR/station-presets-recovery.XXXXXX")
archives=$(mktemp "$SWC_PRODUCTION_STATE_DIR/station-presets-recovery-archives.XXXXXX")
next_config=""
trap 'rm -f -- "$trial_config" "$archives"; if [[ -n "$next_config" ]]; then rm -f -- "$next_config"; fi' EXIT
printf 'source %q\n' "$config" > "$trial_config"
source scripts/streamflow-expansion-settings.sh
swc_streamflow_expansion_settings >> "$trial_config"
printf '\nexport SWC_STATION_SUMMARY_PRESETS=true\nexport SWC_SYNOPSIS_IMPACTS=true\nexport SWC_HOME_IMPACTS=true\nexport SWC_REGIONAL_PRECIPITATION=true\n' >> "$trial_config"
set -a
source "$trial_config"
set +a
test "$SWC_S3_DESTINATION" = s3://cales-climate-reports/climate/watch-staging/
test "$SWC_PRODUCTION_STATE_DIR" = /home/crimmins/.local/state/swclimatewatch-staging
sha256sum site/daily-explorer/archive/wy2025/wy2025-release.json site/daily-explorer/archive/wy2026/wy2026-release.json site/_site/daily-explorer/archive/wy2025/wy2025-release.json site/_site/daily-explorer/archive/wy2026/wy2026-release.json > "$archives"
workload_before=$(sha256sum data/diagnostics/station-summary-presets-daily/workload.csv)
Rscript scripts/test-station-summary-presets-daily.R
# Preserve and verify the original live-run dates; this recovery does not impersonate a new refresh.
Rscript scripts/check-streamflow-expansion-daily.R --run-date "$run_date"
Rscript scripts/check-wildfire-daily.R "$run_date"
Rscript scripts/repair-station-summary-presets-staging.R
Rscript -e 'source("scripts/find-streamflow-test-node.R"); stopifnot(system2(find_streamflow_test_node(),c("scripts/test-station-summary-presets-pilot.cjs","site/stations"))==0L)'
Rscript scripts/publish-site-s3.R
test data/diagnostics/station-summary-presets-daily/staging-publication.rds -nt "$trial_config"
Rscript scripts/check-station-summary-presets-daily.R "$(date +%F)"
Rscript -e 'source("scripts/find-streamflow-test-node.R"); stopifnot(system2(find_streamflow_test_node(),c("scripts/test-station-summary-presets-pilot.cjs","site/_site/stations"))==0L)'
Rscript scripts/check-regional-precipitation-daily.R "$(date +%F)"
Rscript scripts/check-home-impact-daily.R "$(date +%F)"
Rscript scripts/check-synopsis-impacts-daily.R "$(date +%F)"
remote_csv=$(mktemp "$SWC_PRODUCTION_STATE_DIR/station-presets-recovered-remote.XXXXXX")
if ! aws s3 cp "${SWC_S3_DESTINATION}stations/station-explorer-data.csv" "$remote_csv" --only-show-errors; then rm -f -- "$remote_csv"; exit 1; fi
if ! cmp --silent "$remote_csv" site/_site/stations/station-explorer-data.csv; then rm -f -- "$remote_csv"; echo 'STOP: published station rows differ.'; exit 1; fi
rm -f -- "$remote_csv"
sha256sum -c "$archives"
test "$(sha256sum data/diagnostics/station-summary-presets-daily/workload.csv)" = "$workload_before"
test "$(git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD)" = "$production_head"
test "$(sha256sum /home/crimmins/.config/swclimatewatch/production.env)" = "$production_config"
test "$(sha256sum "$config")" = "$staging_config"
backup="${config}.before-station-presets-recovery-$(date +%Y%m%dT%H%M%S)"
cp -p -- "$config" "$backup"
chmod 600 "$backup"
next_config=$(mktemp "${config}.station-presets.XXXXXX")
cat "$config" > "$next_config"
printf '\n# Accepted station preset history-overlay recovery\nexport SWC_STATION_SUMMARY_PRESETS=true\n' >> "$next_config"
chmod 600 "$next_config"
mv -- "$next_config" "$config"
next_config=""
echo "PASS: station preset overlay recovery, browser checks, cached publication and existing daily-release checks. Backup: $backup"
echo 'Automatic presets enabled on staging only. Production unchanged.'
