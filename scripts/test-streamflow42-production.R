# Offline integrity/priming checks. No observation requests or publication.
withr::with_envvar(c(SWC_STREAMFLOW_NETWORK="regional32"),source("scripts/test-streamflow-production.R"))
testthat::test_file("tests/testthat/test-streamflow42-production.R",stop_on_failure=TRUE)
source("scripts/test-streamflow-expansion-daily.R")
source("scripts/test-explorer-frame-sizing.R")
