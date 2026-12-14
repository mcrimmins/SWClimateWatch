# Offline only, with caller flags restored afterward.
withr::with_envvar(c(SWC_REGIONAL_PRECIPITATION="false",SWC_HOME_IMPACTS="false"),{
  source("scripts/test-regional-precipitation-progression.R")
  testthat::test_file("tests/testthat/test-regional-precipitation-daily.R",stop_on_failure=TRUE)
  source("scripts/test-home-impact-daily.R")
})
