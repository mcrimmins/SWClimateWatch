source("scripts/test-regional-precipitation-progression.R")
testthat::test_file("tests/testthat/test-regional-precipitation-staging.R",stop_on_failure=TRUE)
