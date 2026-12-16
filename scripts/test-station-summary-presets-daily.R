# Offline only: no station refresh, site staging or publication.
withr::with_envvar(c(SWC_STATION_SUMMARY_PRESETS="false", SWC_TIMING_ENABLED="false"), {
  source("scripts/test-station-summary-presets-reuse.R")
  testthat::test_file("tests/testthat/test-station-summary-presets-daily.R",stop_on_failure=TRUE)
  testthat::test_file("tests/testthat/test-acis-station-site.R",stop_on_failure=TRUE)
  testthat::test_file("tests/testthat/test-acis-station-publication-audit.R",stop_on_failure=TRUE)
  testthat::test_file("tests/testthat/test-deploy-site-s3.R",stop_on_failure=TRUE)
  testthat::test_file("tests/testthat/test-station-history-integration.R",stop_on_failure=TRUE)
  testthat::test_file("tests/testthat/test-station-history-daily.R",stop_on_failure=TRUE)
})
message("PASS: station preset reuse, standard-page rewrites, missing caches and existing station staging safeguards.")
