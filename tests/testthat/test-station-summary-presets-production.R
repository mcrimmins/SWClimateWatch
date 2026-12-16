source(file.path(project_root,"scripts/check-station-summary-presets-scheduled.R"),local=TRUE)
testthat::test_that("scheduled proof requires the normal updater and a newly built, published snapshot", {
  last <- data.frame(run_utc="2026-12-17 15:10:00 UTC",target_date="2026-12-16",
    station_date="2026-12-16",status="UPDATED",stations=62L)
  published <- list(snapshot="2026-12-16",published_utc="2026-12-17T16:10:00Z")
  modified <- as.POSIXct("2026-12-17 15:20:00",tz="UTC")
  verify <- station_presets_verify_scheduled
  station_presets_verify_scheduled <- function(last,published,work_modified,date)
    verify(last,published,work_modified,date,"2026-12-16T18:00:00Z")
  testthat::expect_true(station_presets_verify_scheduled(last,published,modified,"2026-12-17"))
  testthat::expect_error(station_presets_verify_scheduled(last,published,modified,"2026-12-18"))
  old <- last;old$run_utc <- "2026-12-16 15:10:00 UTC"
  testthat::expect_error(station_presets_verify_scheduled(old,published,modified,"2026-12-17"))
  bad <- last;bad$target_date <- "2026-12-15"
  testthat::expect_error(station_presets_verify_scheduled(bad,published,modified,"2026-12-17"))
  bad <- last;bad$status <- "ERROR"
  testthat::expect_error(station_presets_verify_scheduled(bad,published,modified,"2026-12-17"))
  testthat::expect_error(station_presets_verify_scheduled(last,published,modified-86400,"2026-12-17"))
  early <- published;early$published_utc <- "2026-12-17T15:00:00Z"
  testthat::expect_error(station_presets_verify_scheduled(last,early,modified,"2026-12-17"))
  different <- published;different$snapshot <- "2026-12-15"
  testthat::expect_error(station_presets_verify_scheduled(last,different,modified,"2026-12-17"))
  testthat::expect_error(verify(last,published,modified,"2026-12-17","2026-12-17T15:15:00Z"))
})
