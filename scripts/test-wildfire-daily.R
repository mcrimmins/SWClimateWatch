source("R/wildfire-daily.R")
testthat::test_file("tests/testthat/test-wildfire-daily.R",stop_on_failure=TRUE)
source("scripts/find-streamflow-test-node.R");node<-find_streamflow_test_node()
for(f in c("tests/wildfire-model.cjs","tests/wildfire-explorer-controls.cjs","tests/nws-hazards-model.cjs"))if(system2(node,shQuote(f))!=0L)stop("Wildfire controller regression failed.")
