source("R/streamflow-flood-daily.R")
source("R/streamflow-explorer.R")
withr::with_envvar(c(SWC_STREAMFLOW="true",SWC_STREAMFLOW_FLOOD="true",SWC_DAILY_CONNECTED="true",
  SWC_DAILY_CONNECTED_STAGING="false",SWC_DAILY_WY2025_STAGING="false",SWC_DAILY_ARCHIVE_STAGING="false",
  SWC_S3_DESTINATION="s3://cales-climate-reports/climate/watch-staging/",SWC_PRODUCTION_STATE_DIR="/home/crimmins/.local/state/swclimatewatch-staging"),{
  flood_context_local_refresh<-update_flood_context_daily(download=FALSE,network="data/diagnostics/streamflow-network-pilot/viewer")
  if(flood_context_local_refresh$status=="UNAVAILABLE")stop(flood_context_local_refresh$error)
  build_streamflow_explorer(flood_context=TRUE)
})
message("Combined standard Explorer review built locally from verified caches; no downloads or publication.")
