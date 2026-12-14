#!/usr/bin/env bash
# Isolated cached snapshot; no standard Home replacement or daily refresh.
set -euo pipefail
umask 077
[[ $# == 1 ]] || { echo 'Usage: bash scripts/test-regional-precipitation-staging.sh /path/to/swc-regional-precipitation-trial.tar.gz'; exit 2; }
bundle=$1
cd /home/crimmins/RProjects/SWClimateWatch-staging
set -a
source /home/crimmins/.config/swclimatewatch/staging.env
set +a
export TZ=America/Phoenix
export PATH="/usr/local/bin:/usr/lib/rstudio-server/bin/quarto/bin:/usr/bin:/bin:$PATH"
test "$SWC_S3_DESTINATION" = s3://cales-climate-reports/climate/watch-staging/
test "$SWC_PRODUCTION_STATE_DIR" = /home/crimmins/.local/state/swclimatewatch-staging
exec 9>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 9 || { echo 'STOP: another staging job is running.'; exit 1; }
mkdir -p "$SWC_PRODUCTION_STATE_DIR/logs"
log="$SWC_PRODUCTION_STATE_DIR/logs/regional-precipitation-trial-$(date +%Y%m%dT%H%M%S).log"
exec > >(tee -a "$log") 2>&1
echo "Log: $log"
git rev-parse HEAD
production_head=$(git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD)
production_config=$(sha256sum /home/crimmins/.config/swclimatewatch/production.env)
staging_config=$(sha256sum /home/crimmins/.config/swclimatewatch/staging.env)
Rscript scripts/test-regional-precipitation-staging.R
Rscript scripts/import-regional-precipitation-staging.R "$bundle"
Rscript scripts/check-regional-precipitation-staging.R
release=$(cat data/diagnostics/regional-precipitation-staging/current-release.txt)
id=$(basename "$release")
[[ "$id" =~ ^[a-f0-9]{16}$ ]]
test "$release" = "$(pwd)/data/diagnostics/regional-precipitation-staging/releases/$id"
target="${SWC_S3_DESTINATION}regional-precipitation-trial/releases/$id/"
aws s3 sync "$release/" "$target" --cache-control 'no-cache,max-age=0,must-revalidate' --only-show-errors --no-progress
check="$SWC_PRODUCTION_STATE_DIR/logs/regional-precipitation-uploaded-$id.json"
aws s3 cp "${target}regional-staging-release.json" "$check" --only-show-errors
cmp --silent "$check" "$release/regional-staging-release.json"
test "$(git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD)" = "$production_head"
test "$(sha256sum /home/crimmins/.config/swclimatewatch/production.env)" = "$production_config"
test "$(sha256sum /home/crimmins/.config/swclimatewatch/staging.env)" = "$staging_config"
aws s3 cp data/diagnostics/regional-precipitation-staging/index.html "${SWC_S3_DESTINATION}regional-precipitation-trial/index.html" --cache-control 'no-cache,max-age=0,must-revalidate' --only-show-errors
echo 'PASS: isolated regional precipitation snapshot staged; no source refresh, Home replacement, deletion or daily setting changes.'
echo 'Review: https://cales.arizona.edu/climate/watch-staging/regional-precipitation-trial/'
