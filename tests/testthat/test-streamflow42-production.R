project42<-normalizePath(testthat::test_path("../.."),winslash="/",mustWork=TRUE)
withr::with_dir(project42,source("R/streamflow-expansion-production.R"))
testthat::test_that("expansion seeding preserves newer production and baseline state",{
 withr::local_dir(project42)
 d<-tempfile();dir.create(d);withr::defer(unlink(d,recursive=TRUE))
 input<-file.path(d,"input");output<-file.path(d,"production")
 state_root<-"data/diagnostics/streamflow-network-pilot/state"
 write_state<-function(root,id,date){
  f<-file.path(root,state_root,paste0(id,".rds"));dir.create(dirname(f),recursive=TRUE,showWarnings=FALSE)
  saveRDS(list(id=id,through=date,series="same-series"),f);writeLines(expansion_hash(f),paste0(f,".sha256"));f
 }
 ids<-expansion_review()$id
 for(id in ids)write_state(input,id,"2026-11-29")
 newer<-write_state(output,ids[1],"2026-12-01");newer_hash<-expansion_hash(newer)
 baseline<-write_state(output,streamflow_active_sites("regional32")$id[1],"2026-12-01");baseline_hash<-expansion_hash(baseline)
 status<-file.path(output,"data/diagnostics/streamflow-daily/workflow-status.csv")
 dir.create(dirname(status),recursive=TRUE);writeLines("existing production release",status)
 cache<-paste0("data/raw/streamflow-pilot/",paste(rep("a",64),collapse=""),".json")
 for(root in c(input,output)){f<-file.path(root,cache);dir.create(dirname(f),recursive=TRUE);writeLines(root,f)}
 cache_hash<-expansion_hash(file.path(output,cache))
 paths<-list.files(input,recursive=TRUE)
 seed<-list(directory=input,manifest=list(files=lapply(paths,function(p)list(path=p))))
 report<-prime_streamflow_expansion_inputs(seed,output)
 testthat::expect_equal(nrow(report),10L)
 testthat::expect_identical(report$status[1],"KEPT_NEWER_OR_EQUAL")
 testthat::expect_equal(sum(report$status=="SEEDED"),9L)
 testthat::expect_identical(expansion_hash(newer),newer_hash)
 testthat::expect_identical(expansion_hash(baseline),baseline_hash)
 testthat::expect_identical(readLines(status),"existing production release")
 testthat::expect_identical(expansion_hash(file.path(output,cache)),cache_hash)
 seed$manifest$files<-seed$manifest$files[-1]
 testthat::expect_error(prime_streamflow_expansion_inputs(seed,output),"lacks the ten")
})
testthat::test_that("both deploy callers run the promotion gate before uploads",{
 withr::local_dir(project42)
 code<-readLines("scripts/deploy-site-s3.R")
 gate<-grep('check_streamflow_expansion_daily(report',code,fixed=TRUE)
 upload<-grep('map_hotlinks <- swc_timing_run("Stage stable map links"',code,fixed=TRUE)
 testthat::expect_length(gate,1L)
 testthat::expect_true(gate<upload)
 testthat::expect_false(any(grepl("check_streamflow_expansion_daily",readLines("scripts/publish-site-s3.R"),fixed=TRUE)))
})
