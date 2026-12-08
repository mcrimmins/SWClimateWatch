# Regression: run offline fixtures with accepted VM feature settings inherited.
# All environment changes are confined to this R process and restored on exit.
local({
  flags<-c("SWC_SYNOPSIS_IMPACTS","SWC_DAILY_CONNECTED","SWC_STREAMFLOW","SWC_STREAMFLOW_FLOOD","SWC_WILDFIRE",
    "SWC_NWS_HAZARDS","SWC_STORM_REPORTS","SWC_MONTHLY_MAPS","SWC_WEATHER_MAPS",
    "SWC_WEATHER_PERIOD_MEANS","SWC_EXPLORER_FRAME_SIZING_CHECK")
  environment_names<-c(flags,"SWC_STREAMFLOW_NETWORK","SWC_S3_DESTINATION","SWC_PRODUCTION_STATE_DIR","SWC_NTFY_TOPIC")
  previous<-Sys.getenv(environment_names,unset=NA_character_)
  on.exit(for(name in names(previous))if(is.na(previous[[name]]))Sys.unsetenv(name)else do.call(Sys.setenv,stats::setNames(list(previous[[name]]),name)))
  do.call(Sys.setenv,stats::setNames(rep(list("true"),length(flags)),flags))
  Sys.setenv(SWC_STREAMFLOW_NETWORK="expanded42",
    SWC_S3_DESTINATION="s3://cales-climate-reports/climate/watch-staging/",
    SWC_PRODUCTION_STATE_DIR="/home/crimmins/.local/state/swclimatewatch-staging",
    SWC_NTFY_TOPIC="offline-notification-fixture")
  inherited<-Sys.getenv(environment_names,unset=NA_character_)
  source("scripts/test-update-cycle-timing.R")
  stopifnot(identical(Sys.getenv(environment_names,unset=NA_character_),inherited))
  message("PASS: inherited staging flags do not leak into offline fixtures; caller environment restored.")
})
