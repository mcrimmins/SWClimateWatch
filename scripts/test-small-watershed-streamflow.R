source("R/streamflow-small-watershed.R")
testthat::test_file("tests/testthat/test-streamflow-small-watershed.R",stop_on_failure=TRUE)
source("scripts/find-streamflow-test-node.R");node<-find_streamflow_test_node()
if(system2(node,shQuote("tests/streamflow-small-watershed.cjs"))!=0L)stop("Pilot group model check failed.")
for(f in c("tests/streamflow-controls.cjs","tests/streamflow-explorer.cjs"))if(system2(node,shQuote(f))!=0L)stop("Existing Streamflow controller regression failed.")
if(file.exists(file.path(small_flow_root(),"eligibility.csv"))){validate_small_flow();if(system2(node,c("--check",shQuote(file.path(small_flow_root(),"viewer/streamflow.js"))))!=0L)stop("Generated viewer syntax failed.")}
