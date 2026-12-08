testthat::test_file("tests/testthat/test-streamflow-production-release.R",stop_on_failure=TRUE)
# Load both real checker entry points' imports in a fresh script context.
for(file in c("scripts/check-streamflow-daily.R","scripts/check-streamflow-flood-daily.R")){
  for(expr in parse(file)){
    if(is.call(expr)&&identical(expr[[1]],as.name("source")))eval(expr)else break
  }
}
stopifnot(exists("validate_streamflow_connected",mode="function"),exists("validate_flood_daily_release",mode="function"),exists("validate_connected_static",mode="function"))
message("PASS: production seed integrity, path restrictions, baseline seals and checker imports.")
