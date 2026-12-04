fingerprint_project<-normalizePath(testthat::test_path("../.."),winslash="/",mustWork=TRUE)
source(file.path(fingerprint_project,"R/daily-publish.R"),local=TRUE)

fingerprint_fixture <- function(root,hash,publish) list(
  today=as.Date("2026-12-03"),dry_run=FALSE,force_publish=FALSE,
  destination="s3://fixture/climate/watch/",marker_path=file.path(root,"success.csv"),
  log_path=file.path(root,"runs.csv"),
  prism_update=function()list(summary=data.frame(data_changed=FALSE)),
  explorer_update=function()list(status="STAGED",days=93L,maps=651L,built=0L,reused=93L),
  weather_update=function(today)list(status="DISABLED"),
  storm_reports_update=function(today)list(status="DISABLED"),
  nws_hazards_update=function(today)list(status="DISABLED"),
  streamflow_update=function(today)list(status="DISABLED"),
  wildfire_update=function(today)list(status="DISABLED"),
  snow_update=function(today)list(maps=list(status="OUT_OF_SEASON")),
  station_update=function(today)list(status="UPDATED"),
  monthly_update=function(today)list(status="DISABLED"),
  interactive_update=function(today)list(status="DISABLED"),
  site_fingerprint=hash,publish=publish,notify=function(...)invisible(NULL))
fingerprint_bytes <- function(path)readBin(path,"raw",n=file.info(path)$size)
fingerprint_env <- function(root)withr::local_envvar(c(
  SWC_DAILY_CONNECTED="false",SWC_DAILY_CONNECTED_STAGING="false",SWC_DAILY_WY2025_STAGING="false",
  SWC_DAILY_ARCHIVE_STAGING="false",SWC_STREAMFLOW="false",SWC_STREAMFLOW_FLOOD="false",
  SWC_TIMING_ENABLED="true",SWC_TIMING_PATH=file.path(root,"timings.csv")),.local_envir=parent.frame())

testthat::test_that("required publication fingerprints only after validated publishing",{
  for(reason in c("force","flow-ready","flow-partial","fire-ready","fire-partial","no-marker")){
    root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE));fingerprint_env(root)
    marker<-file.path(root,"success.csv")
    if(reason!="no-marker")swc_daily_publish_write_marker(marker,"old")
    published<-FALSE;hash_calls<-0L;publish_calls<-0L
    args<-fingerprint_fixture(root,function(){
      testthat::expect_true(published)
      hash_calls<<-hash_calls+1L;"after-render"
    },function(dry_run){
      testthat::expect_false(dry_run)
      testthat::expect_identical(swc_daily_publish_read_marker(marker),if(reason=="no-marker")NULL else "old")
      publish_calls<<-publish_calls+1L;published<<-TRUE;list(validation=list(passed=TRUE))
    })
    args$force_publish<-reason=="force"
    if(startsWith(reason,"flow"))args$streamflow_update<-local({status<-if(reason=="flow-ready")"READY"else "PARTIAL";function(today)list(status=status,gauges=42L,cutoff="2026-12-02",requests=42L,seconds=1)})
    if(startsWith(reason,"fire"))args$wildfire_update<-local({status<-if(reason=="fire-ready")"READY"else "PARTIAL";function(today)list(status=status,cutoff="2026-12-02",requests=0L,retry_pending=0L,seconds=1)})
    result<-suppressMessages(do.call(run_swc_daily_publish,args))
    testthat::expect_identical(result$status,"PUBLISHED")
    testthat::expect_identical(publish_calls,1L);testthat::expect_identical(hash_calls,1L)
    testthat::expect_identical(swc_daily_publish_read_marker(marker),"after-render")
    timings<-read.csv(file.path(root,"timings.csv"))
    testthat::expect_false(any(timings$stage=="Fingerprint source site"))
    testthat::expect_true(any(timings$stage=="Fingerprint published source site"&timings$status=="COMPLETE"))
  }
})

testthat::test_that("ordinary comparison retains unchanged skip and post-render success marker",{
  root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE));fingerprint_env(root)
  marker<-file.path(root,"success.csv");swc_daily_publish_write_marker(marker,"old");before<-fingerprint_bytes(marker)
  hash_calls<-0L;publish_calls<-0L
  args<-fingerprint_fixture(root,function(){hash_calls<<-hash_calls+1L;"old"},function(...){publish_calls<<-publish_calls+1L})
  result<-suppressMessages(do.call(run_swc_daily_publish,args))
  testthat::expect_identical(result$status,"SKIPPED_UNCHANGED")
  testthat::expect_identical(hash_calls,1L);testthat::expect_identical(publish_calls,0L)
  testthat::expect_identical(fingerprint_bytes(marker),before)
  hash_calls<-0L
  args$site_fingerprint<-function(){hash_calls<<-hash_calls+1L;if(hash_calls==1L)"changed-before-render"else "after-render"}
  result<-suppressMessages(do.call(run_swc_daily_publish,args))
  testthat::expect_identical(result$status,"PUBLISHED")
  testthat::expect_identical(hash_calls,2L);testthat::expect_identical(publish_calls,1L)
  testthat::expect_identical(swc_daily_publish_read_marker(marker),"after-render")
})

testthat::test_that("preview and publication validation failures never advance existing markers",{
  root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE));fingerprint_env(root)
  marker<-file.path(root,"success.csv");swc_daily_publish_write_marker(marker,"old");before<-fingerprint_bytes(marker)
  hashes<-0L;previews<-0L;uploads<-0L
  args<-fingerprint_fixture(root,function(){hashes<<-hashes+1L;"unexpected"},function(dry_run){testthat::expect_true(dry_run);previews<<-previews+1L})
  args$force_publish<-TRUE;args$dry_run<-TRUE
  result<-suppressMessages(do.call(run_swc_daily_publish,args))
  testthat::expect_identical(result$status,"PREVIEW")
  testthat::expect_identical(hashes,0L);testthat::expect_identical(previews,1L)
  testthat::expect_identical(fingerprint_bytes(marker),before)
  e<-new.env(parent=globalenv());source(file.path(fingerprint_project,"scripts/deploy-site-s3.R"),local=e)
  args$dry_run<-FALSE
  args$publish<-function(dry_run){
    e$swc_deploy_run("fixture-only",character(),"Validate fixture publication",.execute=function(...)1L)
    uploads<<-uploads+1L
  }
  testthat::expect_error(suppressMessages(do.call(run_swc_daily_publish,args)),"S3 upload stopped")
  testthat::expect_identical(uploads,0L);testthat::expect_identical(hashes,0L)
  testthat::expect_identical(fingerprint_bytes(marker),before)
  testthat::expect_identical(tail(read.csv(args$log_path)$status,1),"FAILED")
})

testthat::test_that("fingerprint and upload errors preserve the prior success marker",{
  root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE));fingerprint_env(root)
  marker<-file.path(root,"success.csv");swc_daily_publish_write_marker(marker,"old");before<-fingerprint_bytes(marker)
  publishes<-0L
  args<-fingerprint_fixture(root,function()stop("fingerprint fixture failure"),function(...){publishes<<-publishes+1L})
  testthat::expect_error(suppressMessages(do.call(run_swc_daily_publish,args)),"fingerprint fixture failure")
  testthat::expect_identical(publishes,0L)
  testthat::expect_identical(fingerprint_bytes(marker),before)
  args$force_publish<-TRUE
  testthat::expect_error(suppressMessages(do.call(run_swc_daily_publish,args)),"fingerprint fixture failure")
  testthat::expect_identical(publishes,1L)
  testthat::expect_identical(fingerprint_bytes(marker),before)
  args$publish<-function(...)stop("upload fixture failure")
  testthat::expect_error(suppressMessages(do.call(run_swc_daily_publish,args)),"upload fixture failure")
  testthat::expect_identical(fingerprint_bytes(marker),before)
})
