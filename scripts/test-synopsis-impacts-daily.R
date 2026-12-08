# Offline fixtures only; inherited operational switches do not enable requests.
withr::with_envvar(c(SWC_SYNOPSIS_IMPACTS="false",SWC_DAILY_CONNECTED="false",SWC_DAILY_CONNECTED_STAGING="false",
  SWC_DAILY_WY2025_STAGING="false",SWC_DAILY_ARCHIVE_STAGING="false",SWC_STREAMFLOW="false",SWC_STREAMFLOW_FLOOD="false",
  SWC_WILDFIRE="false",SWC_NWS_HAZARDS="false",SWC_NWS_HAZARDS_STAGING="false",SWC_STORM_REPORTS="false",SWC_STORM_REPORTS_STAGING="false",
  SWC_MONTHLY_MAPS="false",SWC_WEATHER_MAPS="false",SWC_WEATHER_PERIOD_MEANS="false",SWC_STATION_HISTORY="false",
  SWC_EXPLORER_FRAME_SIZING_CHECK="false",SWC_STREAMFLOW_NETWORK="regional32",SWC_TIMING_ENABLED="false",
  SWC_TIMING_PATH=NA_character_,SWC_TIMING_RUN_ID=NA_character_,SWC_TIMING_PARENT_SPAN=NA_character_,
  SWC_S3_DESTINATION=NA_character_,SWC_PRODUCTION_STATE_DIR=NA_character_,
  SWC_NTFY_TOPIC=NA_character_,SWC_NTFY_TOKEN=NA_character_,SWC_NTFY_SERVER=NA_character_,USGS_API_KEY=NA_character_),{
  source("scripts/test-synopsis-impacts-integration.R")
  testthat::test_file("tests/testthat/test-conditions-synopsis-impacts-daily.R",stop_on_failure=TRUE)
  testthat::test_file("tests/testthat/test-conditions-synopsis-site.R",stop_on_failure=TRUE)
  testthat::test_file("tests/testthat/test-daily-publish.R",stop_on_failure=TRUE)
  testthat::test_file("tests/testthat/test-conditional-fingerprint.R",stop_on_failure=TRUE)
})
