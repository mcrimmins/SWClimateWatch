#!/usr/bin/env bash
# Fixture locks only; never invoke the staging main function or updater.
set -euo pipefail
source scripts/profile-update-cycle-staging.sh
swc_timing_staging_guard /home/crimmins/RProjects/SWClimateWatch-staging s3://cales-climate-reports/climate/watch-staging/ /home/crimmins/.local/state/swclimatewatch-staging
if swc_timing_staging_guard /home/crimmins/RProjects/SWClimateWatch s3://cales-climate-reports/climate/watch/ /home/crimmins/.local/state/swclimatewatch 2>/dev/null; then echo "FAIL: production accepted"; exit 1; fi
if swc_timing_staging_guard /home/crimmins/RProjects/SWClimateWatch-staging s3://cales-climate-reports/climate/watch/ /home/crimmins/.local/state/swclimatewatch-staging 2>/dev/null; then echo "FAIL: production destination accepted"; exit 1; fi
command -v flock >/dev/null || { echo "SKIP: flock fixtures require Linux; destination guards passed."; exit 0; }
fixture=$(mktemp)
trap 'rm -f -- "$fixture"' EXIT
swc_timing_require_idle_production "$fixture"
(
  exec 9>"$fixture"
  flock -n 9
  if swc_timing_require_idle_production "$fixture" 2>/dev/null; then echo "FAIL: active lock accepted"; exit 1; fi
)
swc_timing_require_idle_production "$fixture"
if swc_timing_require_idle_production "$fixture.absent" 2>/dev/null; then echo "FAIL: missing lock accepted"; exit 1; fi
echo "PASS: staging destination/state guards and read-only active-job probes; no updater executed."
