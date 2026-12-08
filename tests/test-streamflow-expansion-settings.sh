#!/usr/bin/env bash
set -euo pipefail
source scripts/streamflow-expansion-settings.sh
work=$(mktemp)
trap 'rm -f -- "$work"' EXIT
swc_streamflow_expansion_settings > "$work"
for mode in temporary permanent; do
  export SWC_WILDFIRE=false SWC_NWS_HAZARDS=false SWC_STORM_REPORTS=false
  export SWC_STREAMFLOW=false SWC_STREAMFLOW_FLOOD=false SWC_DAILY_CONNECTED=false
  export SWC_STREAMFLOW_NETWORK=regional32 SWC_DAILY_CONNECTED_STAGING=true
  source "$work"
  for name in SWC_WILDFIRE SWC_NWS_HAZARDS SWC_STORM_REPORTS SWC_STREAMFLOW SWC_STREAMFLOW_FLOOD SWC_DAILY_CONNECTED; do
    [[ "${!name}" == true ]] || { echo "FAIL: $mode omitted $name"; exit 1; }
  done
  [[ "$SWC_STREAMFLOW_NETWORK" == expanded42 && -z "${SWC_DAILY_CONNECTED_STAGING:-}" ]]
done
echo 'PASS: temporary and permanent expanded settings retain wildfire/timeline, hazards and reports.'
