flood_daily_project<-normalizePath(testthat::test_path("../.."),winslash="/",mustWork=TRUE)
withr::local_dir(flood_daily_project)
source(file.path(flood_daily_project,"R/streamflow-flood-daily.R"))
withr::with_dir(flood_daily_project,source("R/streamflow-flood-transfer.R"))
testthat::test_that("completed-run review accepts an explicit date without weakening live/status checks",{
  today<-as.Date("2026-11-29")
  report<-data.frame(status="READY",mode="live",run_date="2026-11-28",requests=1L)
  testthat::expect_identical(flood_check_run_date(today=today),"2026-11-29")
  testthat::expect_error(validate_flood_run_status(report,"2026-11-29"),"--run-date 2026-11-28")
  expected<-flood_check_run_date(c("--run-date","2026-11-28"),today=today)
  testthat::expect_true(validate_flood_run_status(report,expected))
  report$status<-"PARTIAL"
  testthat::expect_error(validate_flood_run_status(report,expected),"READY live")
  report$status<-"READY";report$mode<-"cache_replay"
  testthat::expect_error(validate_flood_run_status(report,expected),"READY live")
  report$mode<-"live";report$requests<-7L
  testthat::expect_error(validate_flood_run_status(report,expected),"six-request")
  testthat::expect_error(flood_check_run_date(c("--run-date","2026-02-30"),today),"valid completed")
  testthat::expect_error(flood_check_run_date(c("--run-date","2026-11-30"),today),"valid completed")
  testthat::expect_error(flood_check_run_date(c("--ignore-date"),today),"Usage")
})
testthat::test_that("flood context is opt-in and seed paths exclude other datasets",{
  withr::local_envvar(c(SWC_STREAMFLOW_FLOOD="false"))
  testthat::expect_identical(update_flood_context_daily()$status,"DISABLED")
  testthat::expect_true(flood_transfer_safe("data/raw/nwps-flood-context/USGS-09498500.json.rds"))
  for(p in c("../data/raw/nwps-flood-context/x.json","data/raw/prism/a.json","data/raw/nwps-flood-context/../x.json","data/raw/nwps-flood-context/link",".env"))testthat::expect_false(flood_transfer_safe(p))
})
testthat::test_that("flood seed corruption is rejected before extraction",{
  d<-tempfile();dir.create(d);withr::defer(unlink(d,recursive=TRUE))
  file<-file.path(d,"seed.tar.gz");writeBin(charToRaw("not a verified archive"),file)
  writeLines(paste(paste(rep("0",64),collapse=""),"seed.tar.gz"),paste0(file,".sha256"))
  testthat::expect_error(verify_flood_transfer(file),"checksum mismatch")
})
flood_daily_fixture<-function(){
  gauges<-lapply(1:32,function(i)list(id=paste0("USGS-",sprintf("%08d",i)),name=paste("Gauge",i),state="AZ",lat=33,lon=-111))
  inventory<-lapply(1:32,function(i)list(lid=paste0("X",sprintf("%04d",i)),state=list(abbreviation="AZ"),latitude=33,longitude=-111,
    status=list(observed=list(primary=2,primaryUnit="ft",secondary=.5,secondaryUnit="kcfs",floodCategory="no_flooding",validTime=format(Sys.time()-3600,"%Y-%m-%dT%H:%M:%SZ",tz="UTC")))))
  list(gauges=gauges,inventory=inventory)
}
testthat::test_that("daily refresh budgets five references plus one inventory and discards embedded/forecast status",{
  withr::local_dir(flood_daily_project);withr::local_envvar(c(SWC_STREAMFLOW_FLOOD="true"))
  root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE))
  env<-new.env(parent=globalenv());sys.source("R/streamflow-flood-daily.R",env)
  env$flood_daily_guard<-function()TRUE;env$flood_daily_root<-function()root
  f<-flood_daily_fixture();refreshed<-character()
  net<-function(network)list(start="2026-08-30",cutoff="2026-11-27",gauges=f$gauges)
  inventory<-function(metrics,download){metrics$requests<-metrics$requests+1L;list(gauges=f$inventory,fetched_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),fresh=TRUE,live=TRUE,error="")}
  refs<-function(g,refresh,metrics){
    i<-match(g$id,vapply(f$gauges,`[[`,character(1),"id"))
    if(refresh){refreshed<<-c(refreshed,g$id);metrics$requests<-metrics$requests+1L}
    metrics$rows[[length(metrics$rows)+1L]]<-data.frame(reused=!refresh)
    list(status=200L,note="",stale=FALSE,fetched_utc="2026-11-28T00:00:00Z",data=list(usgsId=sub("USGS-","",g$id),lid=f$inventory[[i]]$lid,
      state=list(abbreviation="AZ"),latitude=33,longitude=-111,name=g$name,inService=list(enabled=TRUE),
      flood=list(stageUnits="ft",flowUnits="cfs",categories=list(minor=list(stage=5,flow=1000)),impacts=list()),
      status=list(observed=list(primary=99,primaryUnit="ft"),forecast=list(primary=100,primaryUnit="ft",floodCategory="major"))))
  }
  run<-env$update_flood_context_daily(as.Date("2026-11-28"),inventory_request=inventory,reference_request=refs,network_read=net,reference_age=function(id)2)
  testthat::expect_identical(run$status,"READY");testthat::expect_equal(run$requests,6L)
  testthat::expect_length(refreshed,5L);testthat::expect_equal(run$reference_refreshes,5L)
  p<-env$validate_flood_daily_release()
  testthat::expect_equal(p$gauges[[1]]$stage_ft,2)
  testthat::expect_equal(p$gauges[[1]]$flow_cfs,500)
  testthat::expect_false(any(grepl("forecast",names(p$gauges[[1]]),ignore.case=TRUE)))
  old<-digest::digest(file=file.path(root,"release/release.json"),algo="sha256",serialize=FALSE)
  failed<-env$update_flood_context_daily(as.Date("2026-11-28"),inventory_request=function(metrics,download)stop("inventory timeout"),network_read=net)
  testthat::expect_identical(failed$status,"PARTIAL")
  testthat::expect_identical(digest::digest(file=file.path(root,"release/release.json"),algo="sha256",serialize=FALSE),old)
  testthat::expect_match(failed$error,"inventory timeout")
  f$inventory[[1]]$latitude<-20
  result<-env$update_flood_context_daily(as.Date("2026-11-28"),inventory_request=inventory,reference_request=refs,network_read=net,reference_age=function(id)0)
  testthat::expect_identical(result$status,"PARTIAL")
  p<-env$validate_flood_daily_release()
  testthat::expect_null(p$gauges[[1]]$stage_ft)
  testthat::expect_false(p$gauges[[1]]$observed_usable)
})
