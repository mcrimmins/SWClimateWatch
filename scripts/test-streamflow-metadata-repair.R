# Offline only: no USGS requests, cache refresh or publication.
for(file in c("test-streamflow-metadata-repair.R","test-streamflow-pilot.R",
              "test-streamflow-network.R","test-streamflow-daily.R",
              "test-streamflow-expansion-daily.R"))
  testthat::test_file(file.path("tests/testthat",file),stop_on_failure=TRUE)
message("PASS: bounded stale-series metadata repairs and existing daily retention/42-gauge safeguards. No live requests or publication.")
