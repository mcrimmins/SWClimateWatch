station_timing_project<-normalizePath(testthat::test_path("../.."),winslash="/",mustWork=TRUE)
for(file in c("acis-station-inventory.R","acis-station-daily-pilot.R","acis-station-current-prototype.R",
  "acis-station-explorer-prototype.R","acis-station-site.R"))source(file.path(station_timing_project,"R",file),local=TRUE)

station_timing_data <- function(){
  dates<-seq(as.Date("2020-01-01"),as.Date("2020-01-10"),by="day")
  daily<-do.call(rbind,lapply(c("maxt","mint","pcpn"),function(v)data.frame(date=dates,variable=v,
    numeric_value=switch(v,maxt=70,mint=50,pcpn=0.1),observed=TRUE,flag="",source="TEST",trace=FALSE,accumulated=FALSE)))
  list(stations=data.frame(uid=1:2,sid=c("fixture1","fixture2"),name=c("Fixture A","Fixture B"),state="AZ",
    role="fixed",longitude=-111,latitude=34),caches=list(list(uid=1L,as_of=max(dates),daily=daily),NULL),date=max(dates))
}

testthat::test_that("timed station summaries and chart JSON match timing-disabled results",{
  withr::local_dir(station_timing_project)
  root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE))
  withr::local_envvar(c(SWC_TIMING_PATH=file.path(root,"events.csv"),SWC_TIMING_RUN_ID="station-fixture",SWC_TIMING_ENABLED="false"))
  f<-station_timing_data()
  before<-acis_station_explorer_rows(f$stations,f$date,caches=f$caches,periods="7day")
  write_details<-function(path)write_acis_station_explorer_details(f$stations,f$caches,f$date,output_dir=path,
    reference_cache_dir=file.path(root,"normals"),monthly_cache_dir=file.path(root,"monthly"))
  a<-write_details(file.path(root,"untimed"))
  Sys.setenv(SWC_TIMING_ENABLED="true")
  after<-suppressMessages(acis_station_explorer_rows(f$stations,f$date,caches=f$caches,periods="7day"))
  b<-suppressMessages(write_details(file.path(root,"timed")))
  testthat::expect_identical(after,before)
  for(i in seq_along(a))testthat::expect_identical(readLines(a[i]),readLines(b[i]))
  rows<-read.csv(file.path(root,"events.csv"));ends<-rows[rows$event=="END",]
  testthat::expect_true(all(ends$status=="COMPLETE"))
  testthat::expect_true(all(c("station-thresholds","station-summary","station-normals","station-temperature-records",
    "station-precipitation-records","station-monthly-reference","station-detail-output")%in%ends$category))
  testthat::expect_true(all(ends$run_id=="station-fixture"))
})

testthat::test_that("timed candidate validation still protects the last good snapshot",{
  withr::local_dir(station_timing_project)
  root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE))
  withr::local_envvar(c(SWC_TIMING_ENABLED="true",SWC_TIMING_PATH=file.path(root,"events.csv")))
  e<-new.env(parent=environment());source("R/acis-station-site.R",local=e)
  fixture<-function(path,date){
    dir.create(file.path(path,"station-details"),recursive=TRUE)
    for(name in setdiff(e$swc_station_beta_files,c("index.html","station-explorer-data.csv")))writeLines("fixture",file.path(path,name))
    writeLines(paste0('<div id="explorer-data">',date,'</div>'),file.path(path,"index.html"))
    writeLines("{}",file.path(path,"station-details/1.json"))
    write.csv(data.frame(uid=1L,role="fixed",period=acis_station_explorer_periods,as_of=date,
      pcpn_status="AVAILABLE",tmean_status="AVAILABLE",pcpn_value=1,tmean_value=70,pcpn_anomaly=0,pcpn_percentile=50),
      file.path(path,"station-explorer-data.csv"),row.names=FALSE)
  }
  site<-file.path(root,"site");dir.create(site);writeLines("project:",file.path(site,"_quarto.yml"))
  src<-file.path(root,"source");dest<-file.path(site,"stations")
  fixture(src,"2026-12-03");fixture(dest,"2026-12-02")
  old<-tools::md5sum(file.path(dest,c("index.html","station-explorer-data.csv")))
  validate<-e$swc_station_beta_snapshot
  e$swc_station_beta_snapshot<-function(directory){
    if(startsWith(basename(directory),"stations-stage-"))stop("candidate fixture invalid")
    validate(directory)
  }
  testthat::expect_error(suppressMessages(e$swc_station_beta_stage(src,dest)),"candidate fixture invalid")
  testthat::expect_identical(tools::md5sum(file.path(dest,c("index.html","station-explorer-data.csv"))),old)
  rows<-read.csv(file.path(root,"events.csv"))
  testthat::expect_true(any(rows$stage=="station.validate_candidate_snapshot"&rows$status=="FAILED"))
})

testthat::test_that("station audit errors retain failure handling and prevent final staging",{
  withr::local_dir(station_timing_project)
  root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE))
  withr::local_envvar(c(SWC_TIMING_ENABLED="true",SWC_TIMING_PATH=file.path(root,"events.csv")))
  e<-new.env(parent=environment());source("R/acis-station-site.R",local=e)
  e$run_acis_station_explorer_update_pilot<-function(...)list(page="fixture",failures=character(),after=data.frame(pending=FALSE))
  e$sys.source<-function(...)stop("audit fixture failure")
  staged<-FALSE;e$swc_station_beta_finish<-function(...){staged<<-TRUE}
  error<-NULL;e$swc_station_beta_log<-function(row,path){error<<-row$error}
  testthat::expect_error(suppressMessages(e$run_swc_station_beta_update(as.Date("2026-12-04"),log_path=file.path(root,"runs.csv"))),"audit fixture failure")
  testthat::expect_false(staged)
  testthat::expect_identical(error,"audit fixture failure")
  rows<-read.csv(file.path(root,"events.csv"))
  testthat::expect_true(any(rows$stage=="station.publication_audit"&rows$status=="FAILED"))
})

testthat::test_that("measured staging report requires the exact 62-UID roster",{
  root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE))
  stages<-c("station.refresh_and_build","station.period_summaries","station.chart_details","station.seasonal_plots",
    "station.publication_audit","station.atomic_stage","station.validate_candidate_snapshot",paste0("station.uid.",1:62,".summaries"))
  ends<-data.frame(run_id="fixture-62",span_id=paste0("s",seq_along(stages)),parent_span_id="",pid=1L,
    stage=stages,category="station-summary",event="END",status="COMPLETE",elapsed_seconds=0.001,
    started_utc="2026-12-04T00:00:00Z",stringsAsFactors=FALSE)
  starts<-ends;starts$event<-"START";starts$status<-"RUNNING";starts$elapsed_seconds<-NA_real_
  path<-file.path(root,"events.csv");write.csv(rbind(starts,ends),path,row.names=FALSE)
  dir.create(file.path(root,"site/stations"),recursive=TRUE)
  roster_path<-file.path(root,"site/stations/station-explorer-data.csv")
  write.csv(data.frame(uid=1:62),roster_path,row.names=FALSE)
  withr::local_envvar(c(SWC_TIMING_PATH=path,SWC_TIMING_RUN_ID="fixture-62"))
  withr::local_options(list(swc.station.timing.path=NULL,swc.station.timing.run=NULL))
  withr::local_dir(root)
  e<-new.env(parent=globalenv())
  e$source<-function(file)base::source(file.path(station_timing_project,file),local=e)
  suppressMessages(sys.source(file.path(station_timing_project,"scripts/check-station-update-measurements.R"),envir=e))
  testthat::expect_true(all(file.exists(file.path(root,c("station-categories.csv","station-uids.csv","station-spans.csv")))))
  testthat::expect_equal(nrow(read.csv(file.path(root,"station-uids.csv"))),62L)
  write.csv(data.frame(uid=1:61),roster_path,row.names=FALSE)
  testthat::expect_error(suppressMessages(sys.source(file.path(station_timing_project,"scripts/check-station-update-measurements.R"),envir=e)),"62-station roster")
})
