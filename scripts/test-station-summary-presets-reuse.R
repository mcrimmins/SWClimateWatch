source("scripts/test-station-summary-presets-pilot.R")
testthat::test_file("tests/testthat/test-station-summary-presets-reuse.R",stop_on_failure=TRUE)
