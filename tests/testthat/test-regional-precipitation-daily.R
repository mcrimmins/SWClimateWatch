source(testthat::test_path("..","..","R","regional-precipitation-daily.R"))
regional_daily_fixture <- function(root) {
  destination<-"s3://cales-climate-reports/climate/watch-staging/"
  dir.create(file.path(root,"site/pages"),recursive=TRUE)
  dir.create(file.path(root,"scripts"))
  stopifnot(file.copy(testthat::test_path("..","..","scripts/regional-precipitation-progression.js"),file.path(root,"scripts/regional-precipitation-progression.js")))
  writeLines(c("# Current Conditions","## Maps","Existing climate maps","## Synopsis","Existing synopsis"),file.path(root,"site/index.qmd"))
  p<-synopsis_publication_paths(destination,root);dir.create(p$directory,recursive=TRUE)
  saveRDS(list(status="READY",date="2026-09-30"),p$pending)
  input<-file.path(root,"source.txt");writeLines("observations",input)
  dates<-seq(as.Date("1990-10-01"),as.Date("2026-09-30"),by="day")
  dates<-dates[daily_explorer_water_year(dates)%in%c(1991:2020,2026)]
  daily<-do.call(rbind,lapply(c("AZNM","AZ","NM"),function(region)data.frame(date=as.character(dates),region=region,mean=.01,coverage=1)))
  model<-list(daily=daily,cutoff="2026-09-30",review_years=2026L,reference_years=1991:2020,built=1L,reused=0L,
    inputs=data.frame(path=input,md5=unname(tools::md5sum(input))))
  builder<-function(date,root,cache_dir)model
  renderer<-function(payload,region,season,year,path,operational=FALSE){stopifnot(operational);writeBin(as.raw(c(137,80,78,71)),path)}
  list(destination=destination,builder=builder,renderer=renderer,input=input,model=model)
}
regional_daily_render_fixture <- function(root,m) {
  out<-file.path(root,"site/_site");dir.create(out,recursive=TRUE,showWarnings=FALSE)
  file.copy(file.path(root,"site/assets"),out,recursive=TRUE)
  writeLines(c("<html>",m$fragment,"</html>"),file.path(out,"index.html"),useBytes=TRUE)
  out
}
regional_daily_test_env <- function()withr::local_envvar(c(SWC_REGIONAL_PRECIPITATION="true",SWC_S3_DESTINATION="s3://cales-climate-reports/climate/watch-staging/",SWC_PRODUCTION_STATE_DIR="/home/crimmins/.local/state/swclimatewatch-staging"),.local_envir=parent.frame())

testthat::test_that("regional daily publication reuses verified assets and records success only after validation", {
  regional_daily_test_env();root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE))
  x<-regional_daily_fixture(root)
  testthat::expect_true(regional_daily_due(x$destination,root=root))
  m<-stage_regional_precipitation_daily(x$destination,root,x$builder,x$renderer)
  testthat::expect_identical(m$status,"READY")
  testthat::expect_equal(m$requests,0L)
  testthat::expect_false(m$reused)
  testthat::expect_false(file.exists(regional_daily_paths(x$destination,root)$success))
  html<-paste(readLines(file.path(root,"site",m$relative,"index.html")),collapse="\n")
  testthat::expect_false(grepl("Local cached-data pilot",html,fixed=TRUE))
  testthat::expect_match(html,'"operational":true',fixed=TRUE)
  out<-regional_daily_render_fixture(root,m)
  testthat::expect_equal(validate_regional_precipitation_daily(out,x$destination,root)$date,"2026-09-30")
  commit_regional_precipitation_daily(x$destination,root)
  testthat::expect_false(regional_daily_due(x$destination,today=as.Date(Sys.time(),tz="America/Phoenix"),root=root))
  testthat::expect_true(regional_daily_due(x$destination,today=as.Date(Sys.time(),tz="America/Phoenix")+1,root=root))
  again<-stage_regional_precipitation_daily(x$destination,root,x$builder,function(...)stop("Should reuse"))
  testthat::expect_true(again$reused)
  index<-paste(readLines(file.path(root,"site/index.qmd")),collapse="\n")
  testthat::expect_equal(length(regmatches(index,gregexpr("BEGIN REGIONAL PRECIPITATION",index,fixed=TRUE))[[1]]),1L)
  testthat::expect_match(index,"Existing climate maps",fixed=TRUE)
  saved<-tools::md5sum(regional_daily_paths(x$destination,root)$success)
  writeLines("changed",x$input)
  testthat::expect_error(commit_regional_precipitation_daily(x$destination,root),"input changed")
  testthat::expect_identical(tools::md5sum(regional_daily_paths(x$destination,root)$success),saved)
})

testthat::test_that("cutoff mismatch, changed rendered assets and missing current observations are guarded", {
  regional_daily_test_env();root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE))
  x<-regional_daily_fixture(root)
  testthat::expect_error(stage_regional_precipitation_daily("s3://cales-climate-reports/climate/watch/",root,x$builder,x$renderer),"matching dedicated")
  bad<-x$model;bad$cutoff<-"2026-09-29"
  testthat::expect_error(stage_regional_precipitation_daily(x$destination,root,function(...)bad,x$renderer),"cutoffs differ")
  m<-stage_regional_precipitation_daily(x$destination,root,x$builder,x$renderer);out<-regional_daily_render_fixture(root,m)
  writeLines("changed",file.path(out,m$relative,"curves.json"))
  testthat::expect_error(validate_regional_precipitation_daily(out,x$destination,root),"publication asset")
  testthat::expect_false(file.exists(regional_daily_paths(x$destination,root)$success))
  bad<-x$model;bad$daily$mean[bad$daily$date=="2026-09-29"]<-NA_real_
  partial<-progress_payload(bad$daily,bad$review_years,bad$cutoff)
  testthat::expect_identical(regional_daily_status(bad,partial),"PARTIAL")
  b<-partial$views[["AZ-water"]]$curves[[1]]
  testthat::expect_true(is.na(tail(unlist(b$observed),1)))
  withr::local_envvar(c(SWC_REGIONAL_PRECIPITATION="false"))
  testthat::expect_null(stage_regional_precipitation_daily("any",root,function(...)stop("Must stay disabled")))
})

testthat::test_that("Home staging precedes rendering; validation precedes upload and success follows upload", {
  withr::local_envvar(c(SWC_REGIONAL_PRECIPITATION="true"))
  script<-testthat::test_path("..","..","scripts/deploy-site-s3.R")
  context<-new.env();source(script,local=context);calls<-character()
  context$swc_deploy_stage_cached_sources("Rscript","fixture",interactive=FALSE,
    .run=function(command,args,label)calls<<-c(calls,args[1L]))
  testthat::expect_true(match("scripts/stage-regional-precipitation-daily.R",calls)>match("scripts/stage-conditions-synopsis.R",calls))
  text<-readLines(script);check<-grep('validate_regional_precipitation_daily(output_dir,destination)',text,fixed=TRUE)
  upload<-grep('"Upload site to S3"',text,fixed=TRUE);commit<-grep('commit_regional_precipitation_daily(destination)',text,fixed=TRUE)
  testthat::expect_true(length(check)==1L&&check<upload)
  testthat::expect_true(length(commit)==1L&&commit>upload)
  runner<-paste(readLines(testthat::test_path("..","..","scripts/test-regional-precipitation-daily-staging.sh")),collapse="\n")
  testthat::expect_match(runner,"flock -n 8",fixed=TRUE)
  testthat::expect_match(runner,"export SWC_REGIONAL_PRECIPITATION=true",fixed=TRUE)
})
