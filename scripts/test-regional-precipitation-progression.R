testthat::test_file("tests/testthat/test-regional-precipitation-progression.R",stop_on_failure=TRUE)
source("scripts/find-streamflow-test-node.R")
node<-find_streamflow_test_node()
if(system2(node,"scripts/test-regional-precipitation-progression.cjs")!=0L)stop("Regional progression controller checks failed.")
