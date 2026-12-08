#!/usr/bin/env bash
# Isolated staging trial; production and permanent environment files are untouched.
set -euo pipefail
umask 077
if [[ $# -ne 1 ]]; then echo 'Usage: bash scripts/test-wildfire-staging.sh /path/to/swc-wildfire-seed.tar.gz | --cached'; exit 2; fi
bundle=$1
cd /home/crimmins/RProjects/SWClimateWatch-staging
set -a
source /home/crimmins/.config/swclimatewatch/staging.env
set +a
export TZ=America/Phoenix
export PATH="/usr/local/bin:/usr/lib/rstudio-server/bin/quarto/bin:/usr/bin:/bin:$PATH"
test "$SWC_S3_DESTINATION" = 's3://cales-climate-reports/climate/watch-staging/'
test "$SWC_PRODUCTION_STATE_DIR" = '/home/crimmins/.local/state/swclimatewatch-staging'
mkdir -p "$SWC_PRODUCTION_STATE_DIR/logs"
exec 9>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 9 || { echo 'STOP: another staging job is running.'; exit 1; }
log="$SWC_PRODUCTION_STATE_DIR/logs/wildfire-staging-$(date +%Y%m%dT%H%M%S).log"
exec > >(tee -a "$log") 2>&1
echo "Log: $log"
export SWC_WILDFIRE_COMMIT
SWC_WILDFIRE_COMMIT=$(git rev-parse HEAD)
echo "Commit: $SWC_WILDFIRE_COMMIT"
command -v aws >/dev/null
Rscript -e 'source("R/wildfire-staging.R"); streamflow_staging_guard(); source("scripts/find-streamflow-test-node.R"); print(find_streamflow_test_node()); stopifnot(file.exists("site/_site/daily-explorer/connected/connected-release.json"))'
echo '1/4: Verify public wildfire seed; preserve differing existing caches...'
if [[ "$bundle" != --cached ]]; then Rscript scripts/import-wildfire-staging.R "$bundle"; fi
echo '2/4: Test trial routing and build against accepted VM dates (bounded missing wildfire requests only)...'
Rscript scripts/test-wildfire-staging.R
# Keep the previous trial locally; never delete it or alter an operational release.
Rscript -e 'p<-"data/diagnostics/wildfire-staging/viewer"; if(dir.exists(p)){ backup<-paste0(p,"-previous-",format(Sys.time(),"%Y%m%dT%H%M%S")); if(file.exists(backup)||!file.rename(p,backup))stop("Cannot preserve previous trial.") }'
Rscript scripts/build-wildfire-staging.R
Rscript scripts/check-wildfire-staging.R
echo '3/4: Confirm local rendered Explorer matches the accepted staging publication...'
remote_seal="$SWC_PRODUCTION_STATE_DIR/wildfire-published-connected-release.json"
aws s3 cp "${SWC_S3_DESTINATION}daily-explorer/connected/connected-release.json" "$remote_seal" --only-show-errors
cmp --silent "$remote_seal" site/_site/daily-explorer/connected/connected-release.json || { echo 'STOP: rendered/published staging Explorer differs; finish its regular publication before retrying.'; exit 1; }
echo '4/4: Upload only the isolated wildfire trial, without deletion...'
target="${SWC_S3_DESTINATION}daily-explorer/wildfire-trial/"
test "$target" = 's3://cales-climate-reports/climate/watch-staging/daily-explorer/wildfire-trial/'
aws s3 sync data/diagnostics/wildfire-staging/viewer/ "$target" --exclude index.html --cache-control 'no-cache,max-age=0,must-revalidate' --no-progress --only-show-errors
aws s3 cp data/diagnostics/wildfire-staging/viewer/index.html "${target}index.html" --cache-control 'no-cache,max-age=0,must-revalidate' --only-show-errors
aws s3 cp "${target}wildfire-staging-release.json" "$SWC_PRODUCTION_STATE_DIR/wildfire-uploaded-release.json" --only-show-errors
cmp --silent "$SWC_PRODUCTION_STATE_DIR/wildfire-uploaded-release.json" data/diagnostics/wildfire-staging/viewer/wildfire-staging-release.json
echo 'PASS: isolated wildfire staging trial published; production and automatic wildfire updates unchanged.'
echo 'Review: https://cales.arizona.edu/climate/watch-staging/daily-explorer/wildfire-trial/'
