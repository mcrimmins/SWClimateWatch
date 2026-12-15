testthat::test_file("tests/testthat/test-station-summary-presets-pilot.R",stop_on_failure=TRUE)
source("scripts/find-streamflow-test-node.R")
if(system2(find_streamflow_test_node(),"scripts/test-station-summary-presets-pilot.cjs")!=0L)stop("Station preset CSV checks failed.")
