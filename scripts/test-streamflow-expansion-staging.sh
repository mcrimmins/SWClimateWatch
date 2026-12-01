#!/usr/bin/env bash
# Cached isolated review only: no daily settings, standard site or production writes.
set -euo pipefail
umask 077
[[ $# -eq 1 ]] || { echo 'Supply /path/to/swc-streamflow-expansion.tar.gz or --cached'; exit 2; }
cd /home/crimmins/RProjects/SWClimateWatch-staging
set -a
source /home/crimmins/.config/swclimatewatch/staging.env
set +a
export TZ=America/Phoenix
export PATH="/usr/local/bin:/usr/lib/rstudio-server/bin/quarto/bin:/usr/bin:/bin:$PATH"
test "$SWC_S3_DESTINATION" = s3://cales-climate-reports/climate/watch-staging/
test "$SWC_PRODUCTION_STATE_DIR" = /home/crimmins/.local/state/swclimatewatch-staging
mkdir -p "$SWC_PRODUCTION_STATE_DIR/logs"
exec 9>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 9 || { echo 'STOP: another staging job is running.'; exit 1; }
log="$SWC_PRODUCTION_STATE_DIR/logs/streamflow-expansion-$(date +%Y%m%dT%H%M%S).log"
exec > >(tee -a "$log") 2>&1
echo "Log: $log"
git rev-parse HEAD
Rscript scripts/test-streamflow-expansion.R
Rscript scripts/build-streamflow-expansion-staging.R "$1"
Rscript scripts/check-streamflow-expansion-staging.R
before=$(mktemp "$SWC_PRODUCTION_STATE_DIR/expansion-source.XXXXXX")
after=$(mktemp "$SWC_PRODUCTION_STATE_DIR/expansion-upload.XXXXXX")
trap 'rm -f -- "$before" "$after"' EXIT
aws s3 cp "${SWC_S3_DESTINATION}daily-explorer/connected/connected-release.json" "$before" --only-show-errors
cmp --silent "$before" site/_site/daily-explorer/connected/connected-release.json || { echo 'STOP: rendered and published accepted Explorer differ.'; exit 1; }
target="${SWC_S3_DESTINATION}daily-explorer/streamflow-expansion-trial/"
test "$target" = s3://cales-climate-reports/climate/watch-staging/daily-explorer/streamflow-expansion-trial/
aws s3 sync data/diagnostics/streamflow-expansion/viewer/ "$target" --exclude index.html --cache-control 'no-cache,max-age=0,must-revalidate' --no-progress --only-show-errors
aws s3 cp data/diagnostics/streamflow-expansion/viewer/index.html "${target}index.html" --cache-control 'no-cache,max-age=0,must-revalidate' --only-show-errors
aws s3 cp "${target}streamflow-expansion-release.json" "$after" --only-show-errors
cmp --silent "$after" data/diagnostics/streamflow-expansion/viewer/streamflow-expansion-release.json
echo 'PASS: isolated 42-gauge review uploaded; standard Explorer, daily roster and production unchanged.'
echo 'Review: https://cales.arizona.edu/climate/watch-staging/daily-explorer/streamflow-expansion-trial/'
