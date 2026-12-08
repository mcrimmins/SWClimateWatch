# Shared temporary/permanent staging settings. This file contains no credentials.
swc_streamflow_expansion_settings() {
  cat <<'CONFIG'
unset SWC_DAILY_CONNECTED_STAGING SWC_DAILY_WY2025_STAGING SWC_DAILY_ARCHIVE_STAGING SWC_NWS_HAZARDS_STAGING SWC_STORM_REPORTS_STAGING
export SWC_DAILY_CONNECTED=true
export SWC_STREAMFLOW=true
export SWC_STREAMFLOW_FLOOD=true
export SWC_STREAMFLOW_NETWORK=expanded42
export SWC_WILDFIRE=true
export SWC_NWS_HAZARDS=true
export SWC_STORM_REPORTS=true
CONFIG
}
