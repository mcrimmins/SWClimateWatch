#!/usr/bin/env bash
# Isolated static trial only. Does not rebuild or publish the operational site.
set -euo pipefail
umask 077
if [[ $# -ne 1 ]]; then echo 'Usage: bash scripts/test-synopsis-impacts-staging.sh /path/to/swc-synopsis-impacts-trial.tar.gz | --cached'; exit 2; fi
bundle=$1
cd /home/crimmins/RProjects/SWClimateWatch-staging
set -a
source /home/crimmins/.config/swclimatewatch/staging.env
set +a
test "$SWC_S3_DESTINATION" = 's3://cales-climate-reports/climate/watch-staging/'
test "$SWC_PRODUCTION_STATE_DIR" = '/home/crimmins/.local/state/swclimatewatch-staging'
export TZ=America/Phoenix
export PATH="/usr/local/bin:/usr/lib/rstudio-server/bin/quarto/bin:/usr/bin:/bin:$PATH"
mkdir -p "$SWC_PRODUCTION_STATE_DIR/logs"
exec 9>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
flock -n 9 || { echo 'STOP: another staging job is running.'; exit 1; }
log="$SWC_PRODUCTION_STATE_DIR/logs/synopsis-impact-staging-$(date +%Y%m%dT%H%M%S).log"
exec > >(tee -a "$log") 2>&1
echo "Log: $log"
echo "Commit: $(git rev-parse HEAD)"
production_head=$(git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD)
production_config=$(sha256sum /home/crimmins/.config/swclimatewatch/production.env)
command -v aws >/dev/null
Rscript -e 'source("R/conditions-synopsis-impacts-staging.R"); synopsis_stage_guard()'
echo '1/3: Test portable release guards and verify/import the reviewed laptop bundle...'
Rscript -e 'testthat::test_file("tests/testthat/test-conditions-synopsis-impacts-staging.R",stop_on_failure=TRUE)'
if [[ "$bundle" != --cached ]]; then Rscript scripts/import-synopsis-impacts-staging.R "$bundle"; fi
Rscript scripts/check-synopsis-impacts-staging.R
release=$(cat data/diagnostics/synopsis-impacts-staging/current-release.txt)
id=$(basename "$release")
[[ "$id" =~ ^[a-f0-9]{16}$ ]]
test "$release" = "$(pwd)/data/diagnostics/synopsis-impacts-staging/releases/$id"
target="${SWC_S3_DESTINATION}synopsis-impact-trial/releases/$id/"
test "$target" = "s3://cales-climate-reports/climate/watch-staging/synopsis-impact-trial/releases/$id/"
echo '2/3: Upload the content-addressed trial release without deletion...'
aws s3 sync "$release/" "$target" --exclude index.html --cache-control 'no-cache,max-age=0,must-revalidate' --only-show-errors --no-progress
aws s3 cp "$release/index.html" "${target}index.html" --cache-control 'no-cache,max-age=0,must-revalidate' --only-show-errors
check="$SWC_PRODUCTION_STATE_DIR/logs/synopsis-impact-uploaded-$id.json"
aws s3 cp "${target}synopsis-staging-release.json" "$check" --only-show-errors
cmp --silent "$check" "$release/synopsis-staging-release.json"
echo '3/3: Update only the isolated review entry point and check production remained unchanged...'
aws s3 cp data/diagnostics/synopsis-impacts-staging/index.html "${SWC_S3_DESTINATION}synopsis-impact-trial/index.html" --cache-control 'no-cache,max-age=0,must-revalidate' --only-show-errors
test "$(git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD)" = "$production_head"
test "$(sha256sum /home/crimmins/.config/swclimatewatch/production.env)" = "$production_config"
echo 'PASS: isolated synopsis impact highlights and seven-day history staged; production and daily workflow unchanged.'
echo 'Review: https://cales.arizona.edu/climate/watch-staging/synopsis-impact-trial/'
