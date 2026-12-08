source(file.path(project_root,"R/conditions-synopsis-impacts-daily.R"))
source(file.path(project_root,"R/conditions-synopsis-evidence.R"))
source(file.path(project_root,"R/conditions-synopsis-template.R"))
source(file.path(project_root,"R/conditions-synopsis-seasonal-review.R"))
source(file.path(project_root,"R/conditions-synopsis-site.R"))
daily_synopsis_write<-function(x,path){dir.create(dirname(path),recursive=TRUE,showWarnings=FALSE);jsonlite::write_json(x,path,auto_unbox=TRUE,null="null",na="null")}
daily_synopsis_seal<-function(root,name,wrapper=FALSE){
  files<-setdiff(list.files(root,recursive=TRUE),name)
  seal<-lapply(files,function(f)list(path=f,sha256=digest::digest(file=file.path(root,f),algo="sha256",serialize=FALSE)))
  daily_synopsis_write(if(wrapper)list(files=seal)else seal,file.path(root,name))
}
daily_synopsis_context<-function(root){
  e<-new.env()
  for(name in c("build_conditions_synopsis_draft","synopsis_escape_html","synopsis_format_settings","synopsis_date_text","synopsis_format_text","synopsis_comparison_context"))e[[name]]<-get(name,envir=.GlobalEnv)
  e
}
daily_synopsis_render<-function(root){
  dir.create(file.path(root,"site/_site/pages"),recursive=TRUE,showWarnings=FALSE)
  file.copy(file.path(root,"site/synopsis-evidence"),file.path(root,"site/_site"),recursive=TRUE)
  x<-readLines(file.path(root,"site/pages/_synopsis-content.qmd"));x<-x[-c(1L,length(x))]
  writeLines(c('<html><meta charset="utf-8"><body><div role="tab" aria-selected="true">Maps</div><div role="tab" aria-selected="false">Synopsis</div>',x,'</body></html>'),file.path(root,"site/_site/index.html"),useBytes=TRUE)
  writeLines(c('<html><meta charset="utf-8"><body>',x,'</body></html>'),file.path(root,"site/_site/pages/synopsis.html"),useBytes=TRUE)
}
daily_synopsis_env<-function(){withr::local_envvar(c(SWC_SYNOPSIS_IMPACTS="true",SWC_S3_DESTINATION="s3://cales-climate-reports/climate/watch-staging/",
  SWC_PRODUCTION_STATE_DIR="/home/crimmins/.local/state/swclimatewatch-staging",SWC_TIMING_ENABLED="false"),.local_envir=parent.frame())}

testthat::test_that("missing impact caches produce partial coverage without requests or a quiet claim",{
  root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE))
  result<-synopsis_daily_case("2026-12-08",root)
  testthat::expect_equal(result$case$status,"PARTIAL")
  testthat::expect_equal(result$requests,0L)
  testthat::expect_length(result$case$selected,0L)
  testthat::expect_false(result$case$reports$complete)
  testthat::expect_false(result$case$hazards$complete)
  testthat::expect_false(result$case$wildfire$complete)
})
testthat::test_that("sealed flow keeps zero and excludes future endpoints; adjacent fire cases cover a rollover",{
  root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE))
  sources<-synopsis_daily_sources(root)
  gauges<-lapply(1:32,function(i)list(id=paste0("g",i),name=paste("Gauge",i),state="AZ",usgs_url="https://example.org/",hydrograph=paste0("g",i,".json")))
  daily_synopsis_write(list(gauges=gauges),file.path(sources$flow,"streamflow-data.json"))
  for(i in 1:32)daily_synopsis_write(list(id=paste0("g",i),rows=list(
    list(date="2026-10-03",cfs=0,p10=1,p90=10,history_supported=i==1L,sample_count=30,approval="Provisional",qualifier=""),
    list(date="2026-10-04",cfs=100,p10=1,p90=10,history_supported=TRUE))),file.path(sources$flow,paste0("g",i,".json")))
  daily_synopsis_seal(sources$flow,"snapshot-seal.json")
  fire<-list(id="f1",name="Fire",type="WF",state="AZ",discovered="2026-09-30T12:00:00Z",updated="2026-10-03T10:00:00Z",source_url="https://example.org/fire")
  cases<-list(list(start="2026-09-01",end_exclusive="2026-10-01",data="one.json"),list(start="2026-10-01",end_exclusive="2026-11-01",data="two.json"))
  daily_synopsis_write(list(cases=cases,built_utc="2026-10-03T20:00:00Z"),file.path(sources$wildfire,"wildfire-data.json"))
  for(f in c("one.json","two.json"))daily_synopsis_write(list(incidents=list(fire)),file.path(sources$wildfire,f))
  daily_synopsis_seal(sources$wildfire,"release.json",TRUE)
  utils::write.csv(data.frame(status="READY",cutoff="2026-10-03"),file.path(root,"data/processed/wildfire-daily/workflow-status.csv"),row.names=FALSE)
  result<-synopsis_daily_case("2026-10-03",root)
  testthat::expect_equal(result$case$flow$eligible,1L)
  testthat::expect_equal(result$case$flow$low,1L)
  testthat::expect_equal(result$case$flow$high,0L)
  testthat::expect_true(result$case$wildfire$complete)
  testthat::expect_equal(result$case$wildfire$new,1L)
  writeLines("changed",file.path(sources$flow,"g1.json"))
  testthat::expect_equal(synopsis_daily_case("2026-10-03",root)$case$flow$eligible,0L)
})
testthat::test_that("history advances only after successful commit and distinguishes publication day from cutoff",{
  daily_synopsis_env()
  root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE))
  destination<-Sys.getenv("SWC_S3_DESTINATION")
  config<-synopsis_config(file.path(project_root,"config/conditions-synopsis.yml"))
  evidence<-synopsis_seasonal_fixture(synopsis_seasonal_cases()[1L,],config);evidence$data_kind<-NULL
  loader<-function(root)synopsis_site_daily_context(project_root)
  stage<-function(day)stage_conditions_synopsis(root,destination,today=as.Date(day),builder=function()evidence,
    context_loader=daily_synopsis_context,daily_context_loader=loader,impact_builder=function(date,root)synopsis_daily_case(date,root))
  paths<-synopsis_publication_paths(destination,root)
  result<-stage("2026-12-08")
  testthat::expect_equal(result$status,"READY")
  testthat::expect_true(result$impacts_enabled)
  testthat::expect_false(file.exists(paths$success))
  daily_synopsis_render(root)
  validate_conditions_synopsis_publication(file.path(root,"site/_site"),destination,root)
  testthat::expect_false(commit_conditions_synopsis_publication(destination,root,dry_run=TRUE))
  testthat::expect_false(file.exists(paths$success))
  commit_conditions_synopsis_publication(destination,root,published_at=as.POSIXct("2026-12-08 23:00:00",tz="UTC"),daily_context_loader=loader)
  saved<-readRDS(paths$success);testthat::expect_length(saved$history_catalog,1L)
  first<-saved$history_catalog[[1L]]
  testthat::expect_equal(first$publication_date,"2026-12-08")
  testthat::expect_equal(first$snapshot_date,evidence$snapshot_date)
  testthat::expect_equal(first$published_utc,"2026-12-08T23:00:00Z")
  before<-tools::md5sum(file.path(root,"site",first$files$path))
  stage("2026-12-09");daily_synopsis_render(root)
  validate_conditions_synopsis_publication(file.path(root,"site/_site"),destination,root)
  commit_conditions_synopsis_publication(destination,root,published_at=as.POSIXct("2026-12-09 23:00:00",tz="UTC"),daily_context_loader=loader)
  testthat::expect_length(readRDS(paths$success)$history_catalog,2L)
  testthat::expect_identical(tools::md5sum(names(before)),before)
  # Same-day retry replaces the catalog entry, never adds a duplicate day.
  stage("2026-12-09");daily_synopsis_render(root)
  commit_conditions_synopsis_publication(destination,root,published_at=as.POSIXct("2026-12-10 01:00:00",tz="UTC"),daily_context_loader=loader)
  testthat::expect_length(readRDS(paths$success)$history_catalog,2L)
  original<-tools::md5sum(paths$success)
  stage_conditions_synopsis(root,destination,builder=function()stop("failed climate input"),context_loader=daily_synopsis_context,daily_context_loader=loader)
  testthat::expect_false(commit_conditions_synopsis_publication(destination,root,daily_context_loader=loader))
  testthat::expect_identical(tools::md5sum(paths$success),original)
  testthat::expect_true(synopsis_daily_due(destination,as.Date("2026-12-10"),root))
  testthat::expect_false(synopsis_daily_due(destination,as.Date("2026-12-09"),root))
  catalog<-readRDS(paths$success)$history_catalog
  withr::with_envvar(c(SWC_SYNOPSIS_IMPACTS="false"),{
    stage("2026-12-09")
    commit_conditions_synopsis_publication(destination,root)
  })
  testthat::expect_identical(readRDS(paths$success)$history_catalog,catalog)
  testthat::expect_true(synopsis_daily_due(destination,as.Date("2026-12-09"),root))
})

testthat::test_that("successful history keeps seven distinct calendar dates without backfilling gaps",{
  root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE))
  destination<-"s3://cales-climate-reports/climate/watch-staging/"
  paths<-synopsis_publication_paths(destination,root);dir.create(paths$directory,recursive=TRUE)
  loader<-function(root)synopsis_site_daily_context(project_root)
  for(i in 0:8) {
    date<-as.character(as.Date("2026-12-01")+i)
    prior<-if(file.exists(paths$success))readRDS(paths$success)$history_catalog else list()
    entry<-list(id=paste0("edition",i),edition_date=date,publication_date=date,snapshot_date="2026-11-30")
    saveRDS(list(status="READY",impacts_enabled=TRUE,history_entry=entry,history_prior=prior,
      snapshot=list(kind="successful_publication"),date="2026-11-30",impact=list(case=list(status="PARTIAL"),seconds=0)),paths$pending)
    commit_conditions_synopsis_publication(destination,root,published_at=as.POSIXct(paste(date,"20:00:00"),tz="UTC"),daily_context_loader=loader)
  }
  catalog<-readRDS(paths$success)$history_catalog
  testthat::expect_length(catalog,7L)
  dates<-vapply(catalog,`[[`,character(1),"publication_date")
  testthat::expect_identical(dates,as.character(as.Date("2026-12-09")-0:6))
  testthat::expect_equal(anyDuplicated(dates),0L)
})
testthat::test_that("history menu has explicit gaps and wrong production state is rejected",{
  daily_synopsis_env()
  testthat::expect_error(synopsis_daily_guard("s3://cales-climate-reports/climate/watch/"),"matching dedicated")
  menu<-paste(synopsis_daily_menu(list(),as.Date("2026-12-08"),"https://example.org/"),collapse="\n")
  testthat::expect_equal(lengths(regmatches(menu,gregexpr("no saved publication",menu,fixed=TRUE))),7L)
  testthat::expect_false(grepl("reconstruction",menu,fixed=TRUE))
})

testthat::test_that("the daily runner publishes a missing daily edition despite unchanged site bytes",{
  daily_synopsis_env()
  source(file.path(project_root,"R/daily-publish.R"),local=TRUE)
  root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE));withr::local_dir(root)
  marker<-file.path(root,"marker.csv");swc_daily_publish_write_marker(marker,"unchanged")
  calls<-0L
  args<-list(today=as.Date("2026-12-08"),dry_run=FALSE,force_publish=FALSE,marker_path=marker,log_path=NULL,
    destination=Sys.getenv("SWC_S3_DESTINATION"),
    prism_update=function()list(summary=data.frame(data_changed=FALSE)),explorer_update=function()list(status="STAGED"),
    weather_update=function(today)list(status="DISABLED"),storm_reports_update=function(today)list(status="DISABLED"),
    nws_hazards_update=function(today)list(status="DISABLED"),streamflow_update=function(today)list(status="DISABLED"),
    wildfire_update=function(today)list(status="DISABLED"),snow_update=function(today)list(maps=list(status="OUT_OF_SEASON")),
    station_update=function(today)list(status="UPDATED"),monthly_update=function(today)list(status="DISABLED"),
    interactive_update=function(today)list(status="DISABLED"),site_fingerprint=function()"unchanged",
    publish=function(dry_run){calls<<-calls+1L;list()},notify=function(...)invisible(NULL))
  result<-do.call(run_swc_daily_publish,args)
  testthat::expect_equal(result$status,"PUBLISHED")
  testthat::expect_equal(calls,1L)
  before<-tools::md5sum(marker)
  args$publish<-function(dry_run)stop("fixture upload failed")
  testthat::expect_error(do.call(run_swc_daily_publish,args),"fixture upload failed")
  testthat::expect_identical(tools::md5sum(marker),before)
})
