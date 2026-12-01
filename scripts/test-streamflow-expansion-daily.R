testthat::test_file("tests/testthat/test-streamflow-expansion-daily.R",stop_on_failure=TRUE)
source("scripts/find-streamflow-test-node.R");node<-find_streamflow_test_node()
for(f in c("tests/streamflow-controls.cjs","tests/streamflow-explorer.cjs","tests/streamflow-flood-context.cjs"))if(system2(node,shQuote(f))!=0L)stop("Streamflow controls regression failed.")
message("PASS: explicit 42-gauge rollout, reference rotation, verified state seeding and shared browser controls.")
