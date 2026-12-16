source("scripts/test-station-summary-presets-daily.R")
testthat::test_file("tests/testthat/test-station-summary-presets-production.R",stop_on_failure=TRUE)
