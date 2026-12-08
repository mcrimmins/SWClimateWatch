source("R/wildfire-explorer.R")
source("scripts/load-daily-explorer-connected.R")
validate_connected_explorer(full_archive=FALSE)
validate_wildfire_explorer()
centered<-wildfire_centered_client(paste(readLines("scripts/daily-explorer-assets/explorer.js",warn=FALSE),collapse="\n"))
stopifnot(grepl('i - (monthly ? 14 : 3)',centered,fixed=TRUE),
          !grepl('30 days ending',centered,fixed=TRUE),
          grepl('shortLabel(shift(selectedDate,15))',centered,fixed=TRUE))
source("scripts/find-streamflow-test-node.R");node<-find_streamflow_test_node()
for(f in c("wildfire-model.js","wildfire.js","wildfire-shared.js","explorer-context.js"))
  if(system2(node,c("--check",shQuote(file.path("scripts/wildfire-assets",f))))!=0L)stop("Client syntax check failed: ",f)
testthat::test_file("tests/testthat/test-wildfire-pilot.R",stop_on_failure=TRUE)
# Actual accepted control suites protect source behavior while the overlay adds sharing.
for(f in c("tests/wildfire-model.cjs","tests/wildfire-explorer-controls.cjs","tests/wildfire-explorer-data.cjs",
  "tests/test-daily-explorer-selectors-ui.cjs","tests/test-daily-explorer-circulation-ui.cjs","tests/test-daily-explorer-weather-means-ui.cjs",
  "tests/storm-reports-controls.cjs","tests/nws-hazards-model.cjs","tests/streamflow-controls.cjs","tests/streamflow-explorer.cjs",
  "tests/daily-explorer-connected.cjs","tests/daily-explorer-connected-bridge.cjs","tests/streamflow-jumps.cjs")){
  if(system2(node,shQuote(f))!=0L)stop("Explorer regression check failed: ",f)
}
s<-streamflow_explorer_sources()
for(route in c("/","/current/index.html","/archive/wy2025/months/2025-07/index.html","/archive/wy2026/months/2026-01/index.html")){
  r<-wildfire_explorer_response(list(REQUEST_METHOD="GET",PATH_INFO=route),s)
  stopifnot(r$status==200L,grepl("explorer-context.js",rawToChar(r$body),fixed=TRUE))
  if(route!="/")stopifnot(grepl('id="wildfire-panel"',rawToChar(r$body),fixed=TRUE),grepl('id="streamflow-panel"',rawToChar(r$body),fixed=TRUE))
}
stopifnot(wildfire_explorer_response(list(REQUEST_METHOD="POST",PATH_INFO="/"),s)$status==405L,
  wildfire_explorer_response(list(REQUEST_METHOD="GET",PATH_INFO="/wildfire/%2e%2e/secrets"),s)$status==400L,
  wildfire_explorer_response(list(REQUEST_METHOD="HEAD",PATH_INFO="/wildfire/wildfire-data.json"),s)$status==200L)
message("PASS: local wildfire integration, all product control regressions, source retention and real-data timeline consistency. Nothing published.")
