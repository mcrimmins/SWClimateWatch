source("scripts/test-synopsis-impacts-integration.R")
testthat::test_file("tests/testthat/test-conditions-synopsis-impacts-staging.R",stop_on_failure=TRUE)
