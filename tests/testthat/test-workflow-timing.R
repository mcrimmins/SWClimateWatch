timing_project<-normalizePath(testthat::test_path("../.."),winslash="/",mustWork=TRUE)
source(file.path(timing_project,"R/workflow-timing.R"),local=TRUE)
source(file.path(timing_project,"R/update-cycle-measurements.R"),local=TRUE)

timing_fixture <- function() {
  root<-tempfile("timing-test-");dir.create(root)
  list(root=root,path=file.path(root,"events.csv"))
}

testthat::test_that("timing preserves values, conditions, visibility and nested context",{
  f<-timing_fixture();withr::defer(unlink(f$root,recursive=TRUE))
  withr::local_envvar(c(SWC_TIMING_ENABLED="true",SWC_TIMING_PATH=f$path,SWC_TIMING_RUN_ID="fixture",SWC_TIMING_PARENT_SPAN=NA))
  n<-0L
  value<-suppressMessages(swc_timing_run("outer","validation",swc_timing_run("inner","validation",{n<-n+1L;invisible(42L)})))
  testthat::expect_identical(value,42L);testthat::expect_identical(n,1L)
  testthat::expect_false(suppressMessages(withVisible(swc_timing_run("hidden","render",invisible(3))))$visible)
  error<-simpleError("original fixture failure")
  caught<-tryCatch(suppressMessages(swc_timing_run("bad","upload",stop(error))),error=identity)
  testthat::expect_identical(caught,error)
  rows<-read.csv(f$path,stringsAsFactors=FALSE)
  testthat::expect_true(all(rows$run_id=="fixture"))
  testthat::expect_equal(rows$status[rows$stage=="bad"],c("RUNNING","FAILED"))
  testthat::expect_true(all(rows$elapsed_seconds[rows$event=="END"]>=0))
  inner<-rows[rows$stage=="inner"&rows$event=="START",]
  outer<-rows[rows$stage=="outer"&rows$event=="START",]
  testthat::expect_identical(inner$parent_span_id,outer$span_id)
  testthat::expect_identical(Sys.getenv("SWC_TIMING_RUN_ID"),"fixture")
  testthat::expect_identical(Sys.getenv("SWC_TIMING_PARENT_SPAN",unset=NA_character_),NA_character_)
  testthat::expect_false(any(grepl("original fixture failure",readLines(f$path),fixed=TRUE)))
})

testthat::test_that("disabled or unavailable timing cannot change a workflow result",{
  f<-timing_fixture();withr::defer(unlink(f$root,recursive=TRUE))
  withr::local_envvar(c(SWC_TIMING_ENABLED="false",SWC_TIMING_PATH=f$path,SWC_TIMING_RUN_ID=NA))
  testthat::expect_identical(swc_timing_run("disabled","render",7L),7L)
  testthat::expect_false(file.exists(f$path))
  Sys.setenv(SWC_TIMING_ENABLED="true")
  writeLines("wrong,schema",f$path)
  testthat::expect_identical(suppressMessages(swc_timing_run("unwritable","render",8L)),8L)
  testthat::expect_identical(readLines(f$path),"wrong,schema")
  testthat::expect_identical(Sys.getenv("SWC_TIMING_RUN_ID",unset=NA_character_),NA_character_)
})

testthat::test_that("Rscript child inherits run and parent timing identifiers",{
  f<-timing_fixture();withr::defer(unlink(f$root,recursive=TRUE))
  withr::local_envvar(c(SWC_TIMING_ENABLED="true",SWC_TIMING_PATH=f$path,SWC_TIMING_RUN_ID="child-fixture-run",SWC_TIMING_PARENT_SPAN=NA))
  child<-file.path(f$root,"child.R")
  writeLines(c(paste0("source(",encodeString(file.path(timing_project,"R/workflow-timing.R"),quote='"'),")"),
    'swc_timing_run("child-fixture","validation",invisible(17L))'),child)
  rscript<-file.path(R.home("bin"),if(.Platform$OS.type=="windows")"Rscript.exe"else "Rscript")
  output<-suppressMessages(swc_timing_run("parent-fixture","cached-staging",system2(rscript,shQuote(child),stdout=TRUE,stderr=TRUE)))
  testthat::expect_null(attr(output,"status"))
  rows<-read.csv(f$path,stringsAsFactors=FALSE)
  parent<-rows[rows$stage=="parent-fixture"&rows$event=="START",]
  child_row<-rows[rows$stage=="child-fixture"&rows$event=="END",]
  testthat::expect_equal(nrow(child_row),1L)
  testthat::expect_identical(child_row$run_id,"child-fixture-run")
  testthat::expect_identical(child_row$parent_span_id,parent$span_id)
  testthat::expect_false(child_row$pid==parent$pid)
  testthat::expect_true(all(rows$status[rows$event=="END"]=="COMPLETE"))
})

timing_deploy_fixture <- function(root, fail_label=NULL) {
  dir.create(file.path(root,"site/_site"),recursive=TRUE)
  dir.create(file.path(root,"scripts"))
  file.create(file.path(root,c("site/_quarto.yml","site/_site/index.html","scripts/build-map-product-site.R")))
  e<-new.env(parent=globalenv())
  source(file.path(timing_project,"scripts/deploy-site-s3.R"),local=e)
  e$calls<-list()
  e$source<-function(...)invisible(NULL)
  e$Sys.which<-function(x)"aws-fixture"
  e$swc_deploy_quarto<-function()"quarto-fixture"
  e$system2<-function(command,args,stdout,stderr){
    e$calls[[length(e$calls)+1L]]<-list(command=command,args=args)
    if(!is.null(fail_label)&&fail_label%in%args)1L else 0L
  }
  e$swc_cache_version_app<-function(...)invisible(NULL)
  e$swc_deploy_validation_summary<-function()list(current_passed=54L,current_total=54L,archive_passed=352L,archive_total=352L)
  e$swc_daily_publish_validate_explorer<-function(...)TRUE
  e$validate_conditions_synopsis_publication<-function(...)TRUE
  e$stage_map_hotlinks<-function(...)data.frame(id="fixture")
  e$validate_map_hotlinks<-function(...)TRUE
  e$swc_deploy_write_cache_policy<-function(...)file.path(root,"cache-policy.json")
  e$swc_deploy_cache_policy_current<-function(...)TRUE
  e$commit_conditions_synopsis_publication<-function(...)TRUE
  e
}
timing_local_flags <- function(path) withr::local_envvar(c(
  SWC_TIMING_PATH=path,SWC_TIMING_ENABLED="true",SWC_TIMING_RUN_ID=NA,SWC_TIMING_PARENT_SPAN=NA,
  SWC_DAILY_CONNECTED="false",SWC_DAILY_CONNECTED_STAGING="false",SWC_DAILY_WY2025_STAGING="false",
  SWC_DAILY_ARCHIVE_STAGING="false",SWC_STREAMFLOW="false",SWC_STREAMFLOW_FLOOD="false",
  SWC_EXPLORER_FRAME_SIZING_CHECK="false"),.local_envir=parent.frame())

testthat::test_that("real deploy orchestration times staging render validation and uploads without real commands",{
  f<-timing_fixture();withr::defer(unlink(f$root,recursive=TRUE));timing_local_flags(f$path)
  e<-timing_deploy_fixture(f$root)
  withr::local_dir(f$root)
  result<-suppressMessages(e$deploy_swc_site("s3://fixture/climate/watch/",dry_run=FALSE,extra_validation=function(...)TRUE))
  testthat::expect_identical(result$validation$current_passed,54L)
  rows<-read.csv(f$path,stringsAsFactors=FALSE);ends<-rows[rows$event=="END",]
  testthat::expect_true(all(c("cached-staging","render","validation","upload")%in%ends$category))
  testthat::expect_true(all(ends$status=="COMPLETE"))
  testthat::expect_equal(length(unique(rows$run_id)),1L)
  stage<-which(ends$stage=="Stage cached Monthly Climate")
  render<-which(ends$stage=="Render Quarto site")
  check<-which(ends$stage=="Validate earlier Historic Years")
  upload<-which(ends$stage=="Upload stable map links")
  testthat::expect_true(stage<render&&render<check&&check<upload)
  calls<-e$calls[vapply(e$calls,function(x)x$command=="aws-fixture",logical(1))]
  testthat::expect_length(calls,3L)
  testthat::expect_false(any(vapply(calls,function(x)"--delete"%in%x$args,logical(1))))
  testthat::expect_identical(Sys.getenv("SWC_TIMING_RUN_ID",unset=NA_character_),NA_character_)
})

testthat::test_that("a timed validator failure still stops every upload",{
  f<-timing_fixture();withr::defer(unlink(f$root,recursive=TRUE));timing_local_flags(f$path)
  e<-timing_deploy_fixture(f$root,fail_label="scripts/check-current-map-groups.R")
  withr::local_dir(f$root)
  testthat::expect_error(suppressMessages(e$deploy_swc_site("s3://fixture/climate/watch/",dry_run=FALSE)),"S3 upload stopped")
  testthat::expect_false(any(vapply(e$calls,function(x)x$command=="aws-fixture",logical(1))))
  rows<-read.csv(f$path,stringsAsFactors=FALSE)
  testthat::expect_identical(tail(rows$status,1),"FAILED")
})

testthat::test_that("actual map dispatcher preserves calls and saves family failure evidence",{
  f<-timing_fixture();withr::defer(unlink(f$root,recursive=TRUE));timing_local_flags(f$path)
  e<-new.env(parent=globalenv())
  source(file.path(timing_project,"R/update-enabled-prism-maps.R"),local=e)
  expressions<-as.list(body(e$update_enabled_prism_maps))[-1]
  runs<-Filter(function(x)is.call(x)&&identical(x[[1]],as.name("run")),expressions)
  groups<-vapply(runs,function(x)as.character(x[[2]]),character(1))
  builders<-vapply(runs,function(x)as.character(x[[3]]),character(1))
  e$read_map_product_config<-function()data.frame(id="fixture",scale="observed")
  e$map_product_expected_data_dates<-function(...)c(Temperature="2026-12-02",Precipitation="2026-12-02")
  e$map_product_early_water_year_three_day<-function(...)FALSE
  e$plan_enabled_prism_map_updates<-function(...)stats::setNames(rep(list(TRUE),length(groups)),groups)
  calls<-character();fail<-FALSE
  for(i in seq_along(builders)) {
    builder<-builders[i];group<-groups[i]
    assign(builder,local({id<-group;function(...){calls<<-c(calls,id);if(fail&&id==groups[2])stop("map fixture failure");data.frame(path="fixture")}}),envir=e)
  }
  e$refresh_retained_prism_freeze_maps<-function(...)"retained-fixture"
  legacy<-file.path(f$root,"families.csv")
  result<-suppressMessages(e$update_enabled_prism_maps(quiet=TRUE,timing_path=legacy))
  testthat::expect_identical(calls,groups)
  testthat::expect_identical(result$retained_freeze_layout,"retained-fixture")
  testthat::expect_equal(nrow(attr(result,"timings")),length(groups))
  initial<-read.csv(legacy)
  testthat::expect_equal(nrow(initial),length(groups))
  calls<-character();fail<-TRUE
  testthat::expect_error(suppressMessages(e$update_enabled_prism_maps(quiet=TRUE,timing_path=legacy)),"map fixture failure")
  testthat::expect_identical(calls,groups[1:2])
  rows<-read.csv(legacy)
  testthat::expect_identical(tail(rows$status,1),"FAILED")
  testthat::expect_equal(nrow(rows),nrow(initial)+2L)
  events<-read.csv(f$path)
  testthat::expect_true(any(events$stage=="map.retained_freeze_layout"&events$status=="COMPLETE"))
  testthat::expect_identical(tail(events$status,1),"FAILED")
})

testthat::test_that("staging measurement check distinguishes complete evidence from missing stages",{
  f<-timing_fixture();withr::defer(unlink(f$root,recursive=TRUE))
  withr::local_envvar(c(SWC_TIMING_ENABLED="true",SWC_TIMING_PATH=f$path,SWC_TIMING_RUN_ID="measured-fixture",SWC_TIMING_PARENT_SPAN=NA))
  suppressMessages(swc_timing_run("Site publication","publication-total",{
    swc_timing_run("Stage cached fixture","cached-staging",TRUE)
    swc_timing_run("map.fixture","map-family",TRUE)
    for(stage in c("Render Quarto site","Validate rendered maps and pages","Upload stable map links",
      "Upload site to S3","Upload pages, application assets and data with revalidation"))
      swc_timing_run(stage,"fixture",TRUE)
  }))
  result<-suppressMessages(check_update_cycle_measurements(f$path,"measured-fixture"))
  testthat::expect_identical(result$summary$status,"PASS")
  testthat::expect_equal(result$summary$map_families,1L)
  testthat::expect_true(file.exists(file.path(f$root,"measurement-summary.csv")))
  original<-read.csv(f$path,stringsAsFactors=FALSE)
  utils::write.csv(head(original,-1),f$path,row.names=FALSE)
  testthat::expect_error(check_update_cycle_measurements(f$path,"measured-fixture"),"incomplete")
  utils::write.csv(original[original$stage!="Render Quarto site",],f$path,row.names=FALSE)
  testthat::expect_error(check_update_cycle_measurements(f$path,"measured-fixture"),"Render Quarto")
  utils::write.csv(original,f$path,row.names=FALSE)
  testthat::expect_error(check_update_cycle_measurements(f$path,"other-run"),"absent")
})
