#!/usr/bin/env bash
# Isolated trial and cached VM workload measurements; no daily flags or production writes.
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
exec 9>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 9 || { echo 'STOP: staging is running; wait and retry.'; exit 1; }
mkdir -p "$SWC_PRODUCTION_STATE_DIR/logs"
log="$SWC_PRODUCTION_STATE_DIR/logs/station-presets-trial-$(date +%Y%m%dT%H%M%S).log"
exec > >(tee -a "$log") 2>&1
echo "Log: $log"
echo "Commit: $(git rev-parse HEAD)"
production_head=$(git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD)
production_config=$(sha256sum /home/crimmins/.config/swclimatewatch/production.env)
staging_config=$(sha256sum /home/crimmins/.config/swclimatewatch/staging.env)
markers=$(mktemp "$SWC_PRODUCTION_STATE_DIR/station-presets-markers.XXXXXX")
trap 'rm -f -- "$markers"' EXIT
sha256sum site/stations/index.html site/stations/station-explorer-data.csv site/_site/stations/index.html site/_site/stations/station-explorer-data.csv > "$markers"
remote_csv="$SWC_PRODUCTION_STATE_DIR/logs/station-presets-published-$(date +%Y%m%dT%H%M%S).csv"
aws s3 cp "${SWC_S3_DESTINATION}stations/station-explorer-data.csv" "$remote_csv" --only-show-errors
cmp --silent "$remote_csv" site/_site/stations/station-explorer-data.csv || { echo 'STOP: local rendered and published staging stations differ; finish normal staging publication first.'; exit 1; }
Rscript scripts/test-station-summary-presets-reuse.R
Rscript scripts/test-station-summary-presets-staging.R
Rscript scripts/build-station-summary-presets-staging.R
Rscript scripts/check-station-summary-presets-staging.R
release=$(cat data/diagnostics/station-summary-presets-staging/current-release.txt)
id=$(basename "$release")
[[ "$id" =~ ^[a-f0-9]{16}$ ]]
test "$release" = "$(pwd)/data/diagnostics/station-summary-presets-staging/releases/$id"
sha256sum -c "$markers"
test "$(git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD)" = "$production_head"
test "$(sha256sum /home/crimmins/.config/swclimatewatch/production.env)" = "$production_config"
test "$(sha256sum /home/crimmins/.config/swclimatewatch/staging.env)" = "$staging_config"
target="${SWC_S3_DESTINATION}stations/summary-presets-trial/releases/$id/"
aws s3 sync "$release/" "$target" --cache-control 'no-cache,max-age=0,must-revalidate' --only-show-errors --no-progress
check="$SWC_PRODUCTION_STATE_DIR/logs/station-presets-uploaded-$id.json"
aws s3 cp "${target}station-presets-release.json" "$check" --only-show-errors
cmp --silent "$check" "$release/station-presets-release.json"
aws s3 cp data/diagnostics/station-summary-presets-staging/index.html "${SWC_S3_DESTINATION}stations/summary-presets-trial/index.html" --cache-control 'no-cache,max-age=0,must-revalidate' --only-show-errors
echo 'PASS: isolated station presets and VM workload checks staged; standard station page, production and automatic updates unchanged.'
echo 'Review: https://cales.arizona.edu/climate/watch-staging/stations/summary-presets-trial/'
