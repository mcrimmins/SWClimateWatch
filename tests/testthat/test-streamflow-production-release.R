production_flow_project<-normalizePath(testthat::test_path("../.."),winslash="/",mustWork=TRUE)
withr::with_dir(production_flow_project,source("R/streamflow-production-release.R"))
testthat::test_that("production seed excludes maps, secrets, source code and path escapes",{
  good<-c(paste0("data/raw/streamflow-pilot/",paste(rep("a",64),collapse=""),".json.rds"),
    "data/raw/nwps-flood-context/USGS-09498500.json.rds",
    "data/diagnostics/streamflow-network-pilot/state/USGS-09498500.rds.sha256",
    "data/diagnostics/streamflow-daily/release/leaflet-package-LICENSE",
    "data/diagnostics/streamflow-daily/release/index.html",
    "data/diagnostics/streamflow-flood-daily/release/flood-context.json")
  for(p in good)testthat::expect_true(streamflow_production_seed_safe(p))
  for(p in c(".env","site/daily-explorer/archive/wy2025/index.html","data/raw/streamflow-pilot/.env",
    "data/raw/nwps-flood-context/secret.key","data/diagnostics/streamflow-network-pilot/run.sh",
    "data/diagnostics/streamflow-daily/release/../escape.json","/data/diagnostics/streamflow-daily/release/index.html"))testthat::expect_false(streamflow_production_seed_safe(p))
  withr::local_dir(production_flow_project)
  withr::local_envvar(c(SWC_S3_DESTINATION="s3://invalid-test-destination/"))
  testthat::expect_error(streamflow_production_guard(),"dedicated production")
})
testthat::test_that("production bundle checksum mismatch stops before extraction",{
  d<-tempfile();dir.create(d);withr::defer(unlink(d,recursive=TRUE))
  file<-file.path(d,"seed.tar.gz");writeBin(charToRaw("not an accepted release"),file)
  writeLines(paste(paste(rep("0",64),collapse=""),"seed.tar.gz"),paste0(file,".sha256"))
  testthat::expect_error(verify_streamflow_production_seed(file),"checksum mismatch")
})
testthat::test_that("portable seed verifies complete baseline seals and rejects changed contents",{
  withr::local_dir(production_flow_project)
  d<-tempfile();dir.create(d);withr::defer(unlink(d,recursive=TRUE))
  work<-file.path(d,"work");dir.create(work)
  flow<-'data/diagnostics/streamflow-daily/release';flood<-'data/diagnostics/streamflow-flood-daily/release'
  dir.create(file.path(work,flow,"hydrographs"),recursive=TRUE);dir.create(file.path(work,flood),recursive=TRUE)
  ids<-paste0("USGS-",sprintf("%08d",1:32));dates<-as.character(seq(as.Date("2026-08-30"),as.Date("2026-11-27"),by="day"))
  gauges<-lapply(ids,function(id){
    file<-paste0("hydrographs/",id,".json")
    jsonlite::write_json(list(id=id,rows=lapply(dates,function(date)list(date=date))),file.path(work,flow,file),auto_unbox=TRUE)
    list(id=id,hydrograph=file)
  })
  jsonlite::write_json(list(network_assessment=TRUE,start=dates[1],cutoff=tail(dates,1),gauges=gauges),file.path(work,flow,"streamflow-data.json"),auto_unbox=TRUE)
  source("R/streamflow-daily.R",local=TRUE);streamflow_seal_snapshot(file.path(work,flow))
  checked<-"2026-11-28T23:30:56Z"
  jsonlite::write_json(list(schema_version=1L,operational=TRUE,built_utc=checked,gauges=lapply(ids,function(id)list(id=id))),file.path(work,flood,"flood-context.json"),auto_unbox=TRUE)
  jsonlite::write_json(list(schema_version=1L,operational=TRUE,files=list(list(path="flood-context.json",sha256=digest::digest(file=file.path(work,flood,"flood-context.json"),algo="sha256",serialize=FALSE)))),file.path(work,flood,"release.json"),auto_unbox=TRUE)
  paths<-list.files(work,recursive=TRUE)
  m<-list(schema_version=1L,kind="accepted-streamflow-production-seed",source_commit=paste(rep("a",40),collapse=""),flow_cutoff=tail(dates,1),checked_utc=checked,
    files=lapply(paths,function(p)list(path=p,bytes=unname(file.info(file.path(work,p))$size),sha256=digest::digest(file=file.path(work,p),algo="sha256",serialize=FALSE))))
  jsonlite::write_json(m,file.path(work,"production-seed.json"),auto_unbox=TRUE)
  bundle<-file.path(d,"seed.tar.gz")
  pack<-function(){
    withr::with_dir(work,utils::tar(bundle,files=c("production-seed.json",paths),compression="gzip",tar=streamflow_transfer_tar(),extra_flags="--format=ustar"))
    writeLines(paste(digest::digest(file=bundle,algo="sha256",serialize=FALSE),"seed.tar.gz"),paste0(bundle,".sha256"))
  }
  pack();result<-verify_streamflow_production_seed(bundle)
  testthat::expect_identical(result$manifest$flow_cutoff,"2026-11-27")
  testthat::expect_length(result$manifest$files,length(paths))
  writeLines("modified",file.path(work,flow,"streamflow-data.json"));pack()
  testthat::expect_error(verify_streamflow_production_seed(bundle),"Modified production seed file")
})
