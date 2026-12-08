testthat::test_file("tests/testthat/test-streamflow-expansion.R",stop_on_failure=TRUE)
source("scripts/find-streamflow-test-node.R");node<-find_streamflow_test_node()
for(f in c("tests/streamflow-controls.cjs","tests/streamflow-explorer.cjs","tests/streamflow-flood-context.cjs"))if(system2(node,shQuote(f))!=0L)stop("Streamflow browser safeguards failed.")
if(system2(node,c("--check",shQuote("scripts/streamflow-flood-assets/flood-context.js")))!=0L)stop("Flood client syntax failed.")
source("R/streamflow-expansion.R")
if(file.exists(file.path(expansion_root(),"snapshot/streamflow-data.json"))){
 source("R/streamflow-daily.R");streamflow_snapshot_check(file.path(expansion_root(),"snapshot"),expansion_sites()$id)
 message("PASS: exact reviewed 42-gauge snapshot, retained operational 32-site default and source guards.")
}
