# Offline only: no USGS requests, cache refresh or publication.
local({
  # Baseline retry fixtures are not expanded live candidates. Expansion tests
  # explicitly opt into their own 42-gauge settings.
  flags<-c("SWC_STREAMFLOW","SWC_STREAMFLOW_FLOOD","SWC_WILDFIRE","SWC_DAILY_CONNECTED")
  private<-c("USGS_API_KEY","SWC_S3_DESTINATION","SWC_PRODUCTION_STATE_DIR",
    "SWC_NTFY_TOPIC","SWC_NTFY_TOKEN","SWC_NTFY_SERVER")
  environment_names<-c(flags,private,"SWC_STREAMFLOW_NETWORK","SWC_TIMING_ENABLED")
  previous<-Sys.getenv(environment_names,unset=NA_character_)
  on.exit(for(name in names(previous))if(is.na(previous[[name]]))Sys.unsetenv(name)else
    do.call(Sys.setenv,stats::setNames(list(previous[[name]]),name)))
  do.call(Sys.setenv,stats::setNames(rep(list("false"),length(flags)),flags))
  Sys.unsetenv(private)
  Sys.setenv(SWC_STREAMFLOW_NETWORK="regional32",SWC_TIMING_ENABLED="false")
  for(file in c("test-streamflow-metadata-repair.R","test-streamflow-pilot.R",
                "test-streamflow-network.R","test-streamflow-daily.R",
                "test-streamflow-expansion-daily.R"))
    testthat::test_file(file.path("tests/testthat",file),stop_on_failure=TRUE)
  message("PASS: bounded stale-series metadata repairs and existing daily retention/42-gauge safeguards. No live requests or publication.")
})
