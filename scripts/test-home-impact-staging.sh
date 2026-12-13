#!/usr/bin/env bash
# Isolated static summary trial; no Home replacement or daily refresh.
set -euo pipefail
umask 077
[[ $# == 1 ]] || { echo 'Usage: bash scripts/test-home-impact-staging.sh /path/to/swc-home-impact-trial.tar.gz'; exit 2; }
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
log="$SWC_PRODUCTION_STATE_DIR/logs/home-impact-trial-$(date +%Y%m%dT%H%M%S).log"
exec > >(tee -a "$log") 2>&1
echo "Log: $log"
git rev-parse HEAD
production_head=$(git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD)
production_config=$(sha256sum /home/crimmins/.config/swclimatewatch/production.env)
staging_config=$(sha256sum /home/crimmins/.config/swclimatewatch/staging.env)
Rscript scripts/test-home-impact-staging.R
Rscript scripts/import-home-impact-staging.R "$bundle"
Rscript scripts/check-home-impact-staging.R
release=$(cat data/diagnostics/home-impact-staging/current-release.txt)
id=$(basename "$release")
[[ "$id" =~ ^[a-f0-9]{16}$ ]]
test "$release" = "$(pwd)/data/diagnostics/home-impact-staging/releases/$id"
target="${SWC_S3_DESTINATION}impact-summary-trial/releases/$id/"
aws s3 sync "$release/" "$target" --cache-control 'no-cache,max-age=0,must-revalidate' --only-show-errors --no-progress
check="$SWC_PRODUCTION_STATE_DIR/logs/home-impact-uploaded-$id.json"
aws s3 cp "${target}impact-summary-release.json" "$check" --only-show-errors
cmp --silent "$check" "$release/impact-summary-release.json"
aws s3 cp data/diagnostics/home-impact-staging/index.html "${SWC_S3_DESTINATION}impact-summary-trial/index.html" --cache-control 'no-cache,max-age=0,must-revalidate' --only-show-errors
test "$(git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD)" = "$production_head"
test "$(sha256sum /home/crimmins/.config/swclimatewatch/production.env)" = "$production_config"
test "$(sha256sum /home/crimmins/.config/swclimatewatch/staging.env)" = "$staging_config"
echo 'PASS: isolated 30-day impact summary and compact Home preview staged; no deletion, Home replacement or daily setting changes.'
echo 'Review: https://cales.arizona.edu/climate/watch-staging/impact-summary-trial/'
