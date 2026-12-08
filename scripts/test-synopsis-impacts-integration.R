source("scripts/test-synopsis-impacts-pilot.R")
testthat::test_file("tests/testthat/test-conditions-synopsis-impacts-integration.R",stop_on_failure=TRUE)
