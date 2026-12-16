root <- normalizePath(testthat::test_path("..", ".."), winslash="/", mustWork=TRUE)
testthat::test_that("standard integration retains baseline, missing data and reused identities", {
  withr::local_dir(root)
  source("R/station-summary-presets-daily.R", local=TRUE)
  dates <- seq(as.Date("1990-01-01"), as.Date("2026-11-03"), by="day")
  daily <- do.call(rbind,lapply(c("pcpn","maxt","mint"),function(v)
    data.frame(date=dates,variable=v,numeric_value=if(v=="pcpn")0.1 else if(v=="maxt")80 else 40,
      observed=TRUE,flag="",source="fixture",trace=FALSE,accumulated=FALSE)))
  stations <- data.frame(uid=c(1L,2L),sid=c("one","two"),name=c("One","Two"),state="AZ",
    role="fixed",longitude=-110,latitude=32)
  caches <- list(list(uid=1L,as_of=as.Date("2026-11-03"),daily=daily),NULL)
  context <- station_presets_context()
  withr::local_envvar(c(SWC_TIMING_ENABLED="false"))
  baseline <- context$acis_station_explorer_rows(stations,as.Date("2026-11-03"),caches=caches)
  dir <- tempfile(); dir.create(dir); withr::defer(unlink(dir,recursive=TRUE))
  rows <- station_daily_preset_rows(stations,caches,"2026-11-03",baseline,file.path(dir,"cache"),file.path(dir,"work.csv"))
  testthat::expect_equal(rows[1:10,names(baseline)],baseline,ignore_attr=TRUE)
  testthat::expect_equal(nrow(rows),14L)
  testthat::expect_true(all(is.na(rows$pcpn_value[rows$uid==2L])))
  testthat::expect_equal(unique(rows$period_end[rows$period=="monsoon"]),"2026-09-30")
  stations$name[1] <- "Renamed"; baseline$name[baseline$uid==1L] <- "Renamed"
  replay <- station_daily_preset_rows(stations,caches,"2026-11-03",baseline,file.path(dir,"cache"),file.path(dir,"work.csv"))
  testthat::expect_true(all(replay$name[replay$uid==1L]=="Renamed"))
  work <- read.csv(file.path(dir,"work.csv"))
  testthat::expect_equal(work$reference_hits,1L)
  testthat::expect_equal(work$monsoon_hits,1L)
  testthat::expect_equal(work$water_year_hits,1L)
  testthat::expect_equal(work$requests,0L)
  testthat::expect_equal(work$unavailable_caches,1L)
  bad <- rows; bad$period_end[bad$period=="monsoon"] <- "2026-11-03"
  testthat::expect_error(station_daily_preset_validate_rows(bad))
  # The publication-screen rewrite uses the same writer and must preserve presets.
  for (pass in 1:2) {
    context$write_acis_station_explorer_prototype(rows,dir)
    html <- paste(readLines(file.path(dir,"index.html")),collapse="\n")
    testthat::expect_match(html,'value="monsoon"',fixed=TRUE)
    testthat::expect_match(html,'value="water_year"',fixed=TRUE)
    js <- paste(readLines(file.path(dir,"explorer.js")),collapse="\n")
    testthat::expect_match(js,'src="seasonal/index.html?',fixed=TRUE)
    testthat::expect_false(grepl("../../acis-stations/",js,fixed=TRUE))
    testthat::expect_match(js,"SWCStationHistoryTabs",fixed=TRUE)
    testthat::expect_match(js,"SWCStationMonthlyClimatology",fixed=TRUE)
  }
  publication_root <- file.path(dir,"publication")
  source_dir <- file.path(publication_root,"site/stations")
  rendered <- file.path(publication_root,"site/_site/stations")
  dir.create(source_dir,recursive=TRUE);dir.create(rendered,recursive=TRUE)
  context$write_acis_station_explorer_prototype(rows,source_dir)
  source("R/station-history-integration.R",local=context)
  # Reproduce the final daily history overlay, including a repeated refresh.
  for(pass in 1:2) {
    context$station_history_refresh_assets(source_dir,source_dir)
    testthat::expect_true(station_daily_preset_validate_assets(source_dir))
    testthat::expect_match(paste(readLines(file.path(source_dir,"index.html")),collapse="\n"),
      'src="station-history-tabs.js"',fixed=TRUE)
  }
  dir.create(file.path(source_dir,"station-details"));dir.create(file.path(source_dir,"seasonal"))
  for(uid in stations$uid)writeLines("{}",file.path(source_dir,"station-details",paste0(uid,".json")))
  writeLines("fixture",file.path(source_dir,"seasonal/index.html"))
  file.copy(list.files(source_dir,full.names=TRUE),rendered,recursive=TRUE)
  report <- file.path(publication_root,"data/diagnostics/station-summary-presets-daily/workload.csv")
  dir.create(dirname(report),recursive=TRUE);file.copy(file.path(dir,"work.csv"),report)
  destination <- "s3://cales-climate-reports/climate/watch-staging/"
  testthat::expect_error(station_daily_presets_publication(dirname(rendered),"s3://elsewhere/",publication_root))
  record <- commit_station_daily_presets(dirname(rendered),destination,publication_root)
  success <- station_daily_presets_success_path(destination,publication_root)
  testthat::expect_true(file.exists(success))
  sealed <- readBin(success,"raw",n=file.info(success)$size)
  # Matching stale files on BOTH sides must also fail before publication.
  for(target in c(source_dir,rendered))file.copy("scripts/station-explorer-assets/station-chart-tools.js",
    file.path(target,"station-chart-tools.js"),overwrite=TRUE)
  testthat::expect_error(commit_station_daily_presets(dirname(rendered),destination,publication_root),"browser assets")
  testthat::expect_identical(readBin(success,"raw",n=file.info(success)$size),sealed)
  for(target in c(source_dir,rendered)) {
    exports <- station_presets_exports(paste(readLines("scripts/station-explorer-assets/station-chart-tools.js"),collapse="\n"))
    writeLines(exports,file.path(target,"station-chart-tools.js"))
  }
  cat("tamper",file=file.path(rendered,"explorer.js"),append=TRUE)
  testthat::expect_error(commit_station_daily_presets(dirname(rendered),destination,publication_root))
  testthat::expect_identical(readBin(success,"raw",n=file.info(success)$size),sealed)
  context$write_acis_station_explorer_prototype(baseline,dir)
  html <- paste(readLines(file.path(dir,"index.html")),collapse="\n")
  testthat::expect_false(grepl('value="monsoon"',html,fixed=TRUE))
  # Exercise the real daily builder switch while isolating unrelated chart work.
  original_module <- context$swc_station_presets_module
  context$swc_station_presets_module <- function() {
    module <- original_module()
    original_rows <- module$station_daily_preset_rows
    module$station_daily_preset_rows <- function(stations,caches,snapshot,baseline)
      original_rows(stations,caches,snapshot,baseline,file.path(dir,"cache"),file.path(dir,"work.csv"))
    module
  }
  context$write_acis_station_explorer_details <- function(...)character()
  context$write_acis_station_seasonal_site <- function(...)NULL
  context$write_acis_station_explorer_prototype <- function(...)"fixture"
  built <- withr::with_envvar(c(SWC_STATION_SUMMARY_PRESETS="true"),
    context$build_acis_station_explorer_prototype(as_of="2026-11-03",stations=stations,cached=caches,output_dir=dir))
  testthat::expect_equal(nrow(built$rows),14L)
  disabled <- withr::with_envvar(c(SWC_STATION_SUMMARY_PRESETS="false"),
    context$build_acis_station_explorer_prototype(as_of="2026-11-03",stations=stations,cached=caches,output_dir=dir))
  testthat::expect_equal(disabled$rows,baseline,ignore_attr=TRUE)
})
