#!/usr/bin/env bash
# Full staging daily run with temporary timing settings; production is untouched.
set -euo pipefail
umask 077

swc_timing_staging_guard() {
  [[ $1 == /home/crimmins/RProjects/SWClimateWatch-staging &&
     $2 == s3://cales-climate-reports/climate/watch-staging/ &&
     $3 == /home/crimmins/.local/state/swclimatewatch-staging ]] || {
    echo "STOP: timing publication requires the dedicated staging checkout, destination and state." >&2
    return 1
  }
}
swc_timing_require_idle_production() {
  local lock=${1:-/home/crimmins/.local/state/swclimatewatch/daily.lock}
  [[ -f "$lock" ]] || { echo "STOP: cannot confirm production is idle; its existing daily lock file is missing." >&2; return 1; }
  # Read-only, momentary shared probe. Do not retain a lock that could block cron.
  (
    exec 7<"$lock"
    flock -s -n 7 || {
      echo "STOP: production is running. Leave it untouched; retry this staging measurement after it finishes." >&2
      exit 1
    }
  )
}

swc_profile_staging_main() {
  [[ $# == 0 ]] || { echo "Usage: bash scripts/profile-update-cycle-staging.sh"; return 2; }
  cd /home/crimmins/RProjects/SWClimateWatch-staging
  local config=/home/crimmins/.config/swclimatewatch/staging.env
  set -a
  source "$config"
  if [[ -r /home/crimmins/.config/swclimatewatch/usgs.env ]]; then source /home/crimmins/.config/swclimatewatch/usgs.env; fi
  set +a
  export TZ=America/Phoenix
  export PATH="/usr/local/bin:/usr/lib/rstudio-server/bin/quarto/bin:/usr/bin:/bin:$PATH"
  swc_timing_staging_guard "$(pwd -P)" "$SWC_S3_DESTINATION" "$SWC_PRODUCTION_STATE_DIR"
  swc_timing_require_idle_production
  [[ -n ${USGS_API_KEY:-} ]] || { echo "STOP: private USGS_API_KEY is missing."; return 1; }
  source scripts/streamflow-expansion-settings.sh
  eval "$(swc_streamflow_expansion_settings)"
  export SWC_EXPLORER_FRAME_SIZING_CHECK=true
  exec 8>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
  flock -n 8 || { echo "STOP: another staging job is running."; return 1; }

  local measurement_id="staging-$(date +%Y%m%dT%H%M%S)-$$"
  local measurement_dir="$SWC_PRODUCTION_STATE_DIR/update-cycle-timing/$measurement_id"
  mkdir -p "$measurement_dir"
  exec > >(tee -a "$measurement_dir/measurement.log") 2>&1
  echo "Measurements: $measurement_dir"
  echo "Commit: $(git rev-parse HEAD)"
  echo "Production checkout, configuration and publication destination will not be changed."
  sha256sum "$config" > "$measurement_dir/staging-config-before.sha256"
  sha256sum /home/crimmins/.config/swclimatewatch/production.env > "$measurement_dir/production-config-before.sha256"
  git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD > "$measurement_dir/production-commit-before.txt"
  sha256sum site/daily-explorer/archive/wy2025/wy2025-release.json site/daily-explorer/archive/wy2026/wy2026-release.json > "$measurement_dir/archives-before.sha256"
  local temporary_config
  temporary_config=$(mktemp "$SWC_PRODUCTION_STATE_DIR/timing-config.XXXXXX")
  swc_timing_temporary_config=$temporary_config
  # The trap removes only this temporary settings file, never data or reports.
  trap 'if [[ -n ${swc_timing_temporary_config:-} ]]; then rm -f -- "$swc_timing_temporary_config"; fi' EXIT
  printf 'source %q\n' "$config" > "$temporary_config"
  if [[ -r /home/crimmins/.config/swclimatewatch/usgs.env ]]; then
    printf 'source /home/crimmins/.config/swclimatewatch/usgs.env\n' >> "$temporary_config"
  fi
  swc_streamflow_expansion_settings >> "$temporary_config"
  printf 'export SWC_EXPLORER_FRAME_SIZING_CHECK=true\n' >> "$temporary_config"

  echo "1/4: Offline tests and cached monthly-page reconciliation (outside the measured daily run)..."
  Rscript scripts/test-station-update-timing.R
  Rscript scripts/stage-cached-prism-monthly-site.R
  export SWC_TIMING_ENABLED=true
  export SWC_TIMING_RUN_ID="$measurement_id"
  export SWC_TIMING_PATH="$measurement_dir/events.csv"
  unset SWC_TIMING_PARENT_SPAN
  printf 'export SWC_TIMING_ENABLED=true\nexport SWC_TIMING_RUN_ID=%q\nexport SWC_TIMING_PATH=%q\n' "$measurement_id" "$SWC_TIMING_PATH" >> "$temporary_config"
  chmod 600 "$temporary_config"
  local started="$measurement_dir/daily-start.marker"
  touch "$started"
  echo "2/4: Full standard staging daily refresh, render, validation and staging-only upload..."
  # Readiness and the real runner acquire the staging lock themselves.
  flock -u 8
  exec 8>&-
  swc_timing_require_idle_production
  SWC_PRODUCTION_CONFIG="$temporary_config" bash scripts/run-production-daily.sh --check
  SWC_PRODUCTION_CONFIG="$temporary_config" bash scripts/run-production-daily.sh
  exec 8>"$SWC_PRODUCTION_STATE_DIR/daily.lock"
  flock -n 8 || { echo "STOP: another staging job began; retain measurements and verify after it finishes."; return 1; }
  for report in data/diagnostics/streamflow-daily/workflow-status.csv data/diagnostics/streamflow-flood-daily/workflow-status.csv; do
    [[ "$report" -nt "$started" ]] || { echo "STOP: no new $report; the daily runner may have skipped."; return 1; }
  done
  echo "3/4: Verify the dated release, retained archives and measurement completeness..."
  local run_date
  run_date=$(Rscript -e 'x<-read.csv("data/diagnostics/streamflow-flood-daily/workflow-status.csv"); stopifnot(nrow(x)==1); cat(x$run_date)')
  Rscript scripts/check-streamflow-expansion-daily.R --run-date "$run_date"
  Rscript scripts/check-streamflow-flood-daily.R --run-date "$run_date"
  Rscript scripts/check-explorer-frame-sizing.R
  Rscript -e 'source("R/update-cycle-measurements.R"); check_update_cycle_measurements(Sys.getenv("SWC_TIMING_PATH"),Sys.getenv("SWC_TIMING_RUN_ID"))'
  sha256sum -c "$measurement_dir/archives-before.sha256"
  sha256sum -c "$measurement_dir/staging-config-before.sha256"
  sha256sum -c "$measurement_dir/production-config-before.sha256"
  [[ "$(git -C /home/crimmins/RProjects/SWClimateWatch rev-parse HEAD)" == "$(cat "$measurement_dir/production-commit-before.txt")" ]]
  echo "4/4: Save a compact timing report..."
  Rscript scripts/review-update-cycle-timing.R > "$measurement_dir/review.txt" 2>&1
  if ! Rscript scripts/check-station-update-measurements.R > "$measurement_dir/station-review.txt" 2>&1; then
    cat "$measurement_dir/station-review.txt"
    echo "STOP: staging publication finished, but station timing verification needs attention. Reports were retained."
    return 1
  fi
  tar -czf "$measurement_dir/timing-reports.tar.gz" -C "$measurement_dir" events.csv stages.csv totals.csv measurement-summary.csv review.txt station-categories.csv station-uids.csv station-spans.csv station-review.txt
  echo "PASS: full staging daily timing run published and verified; production code and configuration unchanged."
  echo "Measurements: $measurement_dir"
  echo "Share: $measurement_dir/timing-reports.tar.gz"
  echo "Review: https://cales.arizona.edu/climate/watch-staging/pages/daily-explorer.html"
  rm -f -- "$temporary_config"
  temporary_config=""
  swc_timing_temporary_config=""
}
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then swc_profile_staging_main "$@"; fi
