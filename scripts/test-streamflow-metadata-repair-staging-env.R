# Exercise the offline runner under staging-like settings and verify restoration.
local({
  flags<-c("SWC_STREAMFLOW","SWC_STREAMFLOW_FLOOD","SWC_WILDFIRE","SWC_DAILY_CONNECTED")
  environment_names<-c(flags,"SWC_STREAMFLOW_NETWORK","SWC_S3_DESTINATION",
    "SWC_PRODUCTION_STATE_DIR","USGS_API_KEY","SWC_NTFY_TOPIC","SWC_NTFY_TOKEN",
    "SWC_NTFY_SERVER","SWC_TIMING_ENABLED")
  previous<-Sys.getenv(environment_names,unset=NA_character_)
  on.exit(for(name in names(previous))if(is.na(previous[[name]]))Sys.unsetenv(name)else
    do.call(Sys.setenv,stats::setNames(list(previous[[name]]),name)))
  do.call(Sys.setenv,stats::setNames(rep(list("true"),length(flags)),flags))
  Sys.setenv(SWC_STREAMFLOW_NETWORK="expanded42",
    SWC_S3_DESTINATION="s3://cales-climate-reports/climate/watch-staging/",
    SWC_PRODUCTION_STATE_DIR="/home/crimmins/.local/state/swclimatewatch-staging",
    USGS_API_KEY="offline-fixture-not-a-key",SWC_NTFY_TOPIC="offline-fixture",
    SWC_TIMING_ENABLED="true")
  inherited<-Sys.getenv(environment_names,unset=NA_character_)
  source("scripts/test-streamflow-metadata-repair.R")
  stopifnot(identical(Sys.getenv(environment_names,unset=NA_character_),inherited))
  message("PASS: staging settings are isolated from offline Streamflow fixtures and restored afterward.")
})
