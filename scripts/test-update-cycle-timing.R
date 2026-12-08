# Offline synthetic/mocked checks only. No rebuild, render, notification or S3.
local({
  # Fixture tests run from tests/testthat and must not inherit a live VM's
  # feature guards, default update hooks or notification configuration.
  feature_flags<-c("SWC_SYNOPSIS_IMPACTS","SWC_DAILY_CONNECTED","SWC_DAILY_CONNECTED_STAGING","SWC_DAILY_WY2025_STAGING",
    "SWC_DAILY_ARCHIVE_STAGING","SWC_STREAMFLOW","SWC_STREAMFLOW_FLOOD","SWC_WILDFIRE",
    "SWC_STORM_REPORTS","SWC_STORM_REPORTS_STAGING","SWC_NWS_HAZARDS","SWC_NWS_HAZARDS_STAGING",
    "SWC_MONTHLY_MAPS","SWC_WEATHER_MAPS","SWC_WEATHER_PERIOD_MEANS","SWC_EXPLORER_FRAME_SIZING_CHECK","SWC_STATION_HISTORY")
  unset_for_tests<-c("SWC_S3_DESTINATION","SWC_PRODUCTION_STATE_DIR","SWC_NTFY_TOPIC","SWC_NTFY_TOKEN","SWC_NTFY_SERVER","USGS_API_KEY")
  old<-Sys.getenv(unique(c(feature_flags,unset_for_tests,"SWC_STREAMFLOW_NETWORK",
    "SWC_TIMING_PATH","SWC_TIMING_ENABLED","SWC_TIMING_RUN_ID","SWC_TIMING_PARENT_SPAN")),unset=NA_character_)
  on.exit(for(name in names(old))if(is.na(old[[name]]))Sys.unsetenv(name)else do.call(Sys.setenv,stats::setNames(list(old[[name]]),name)))
  do.call(Sys.setenv,stats::setNames(rep(list("false"),length(feature_flags)),feature_flags))
  Sys.unsetenv(unset_for_tests)
  Sys.setenv(SWC_STREAMFLOW_NETWORK="regional32")
  root<-normalizePath(".",winslash="/",mustWork=TRUE)
  out<-file.path(root,"data/diagnostics/update-cycle-timing/local-tests")
  dir.create(out,recursive=TRUE,showWarnings=FALSE)
  Sys.setenv(SWC_TIMING_ENABLED="true",SWC_TIMING_PATH=file.path(out,"events.csv"))
  Sys.unsetenv(c("SWC_TIMING_RUN_ID","SWC_TIMING_PARENT_SPAN"))
  filter<-getOption("swc.timing.test.filter","^(conditional-fingerprint|workflow-timing|update-enabled-prism-maps|deploy-site-s3|daily-update|daily-publish|streamflow42-production)$")
  result<-testthat::test_dir("tests/testthat",filter=filter,reporter="summary",stop_on_failure=TRUE)
  message("PASS: offline workflow timing, map plans, daily orchestration and publication safeguards. No live commands or requests.")
})
