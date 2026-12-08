source(testthat::test_path("..","..","R","conditions-synopsis-impacts-staging.R"))

synopsis_stage_fixture <- function(root) {
  dir.create(root,recursive=TRUE)
  dates<-synopsis_history_dates("2026-11-03")
  history<-data.frame(date=dates,path=paste0("history/",dates,"/synopsis.html"),status="SAVED_RECONSTRUCTION")
  for(i in seq_along(dates)) {
    path<-file.path(root,history$path[i]);dir.create(dirname(path),recursive=TRUE)
    writeLines(paste0('<html><p>Saved local reconstruction for ',dates[i],'. This is not a previously published daily synopsis.</p><a href="../../index.html">Index</a><a href="evidence.json">Evidence</a></html>'),path)
    jsonlite::write_json(list(sources=list(local_path="C:/private/build"),cases=list()),file.path(dirname(path),"evidence.json"),auto_unbox=TRUE)
  }
  writeLines(paste0('<html>',paste0('<a href="',history$path,'">Day</a>',collapse=""),'</html>'),file.path(root,"index.html"))
  utils::write.csv(history,file.path(root,"history.csv"),row.names=FALSE)
  saveRDS(list(latest="2026-11-03",history=history),file.path(root,"integration-model.rds"))
  root
}
synopsis_stage_fixture_tar <- function(viewer,archive) {
  old<-setwd(dirname(viewer));on.exit(setwd(old),add=TRUE)
  paths<-paste0(basename(viewer),"/",list.files(viewer,recursive=TRUE))
  utils::tar(archive,paths,compression="gzip",tar="internal")
  writeBin(charToRaw(paste0(paste(synopsis_stage_hash(archive),basename(archive),sep="  "),"\n")),paste0(archive,".sha256"))
}
testthat::test_that("production guards and unsafe paths stop before import", {
  testthat::expect_error(synopsis_stage_guard("s3://cales-climate-reports/climate/watch/","/home/crimmins/.local/state/swclimatewatch"),"exact staging")
  testthat::expect_error(synopsis_stage_guard("s3://cales-climate-reports/climate/watch-staging/","wrong"),"exact staging")
  testthat::expect_true(synopsis_stage_guard("s3://cales-climate-reports/climate/watch-staging/","/home/crimmins/.local/state/swclimatewatch-staging"))
  for(path in c("../escape","/absolute","a/../b","a//b","C:/a","a\\b"))testthat::expect_false(synopsis_stage_safe(path))
  testthat::expect_true(synopsis_stage_safe("history/2026-11-03/synopsis.html"))
})
testthat::test_that("portable transfer removes build paths and imports without operational caches", {
  project<-normalizePath(testthat::test_path("..",".."),winslash="/",mustWork=TRUE)
  withr::local_dir(project)
  root<-tempfile("synopsis-transfer-test-",tmpdir="data/diagnostics");dir.create(root,recursive=TRUE)
  withr::defer(unlink(root,recursive=TRUE))
  root<-normalizePath(root,winslash="/",mustWork=TRUE)
  source<-synopsis_stage_fixture(file.path(root,"source"));viewer<-file.path(root,"work/viewer")
  head<-trimws(system2("git",c("rev-parse","HEAD"),stdout=TRUE));validated<-FALSE
  prepare_synopsis_staging_viewer(source,viewer,head,.validate=function(path){validated<<-TRUE})
  testthat::expect_true(validated)
  manifest<-validate_synopsis_staging_viewer(viewer)
  testthat::expect_equal(length(manifest$history),7L)
  testthat::expect_false(file.exists(file.path(viewer,"integration-model.rds")))
  testthat::expect_false(grepl("C:/private",synopsis_integration_read_html(file.path(viewer,"history/2026-11-03/evidence.json")),fixed=TRUE))
  archive<-file.path(root,"bundle.tar.gz");synopsis_stage_fixture_tar(viewer,archive)
  withr::local_envvar(c(SWC_S3_DESTINATION="s3://cales-climate-reports/climate/watch-staging/",
    SWC_PRODUCTION_STATE_DIR="/home/crimmins/.local/state/swclimatewatch-staging"))
  imported<-import_synopsis_staging(archive,root=file.path(root,"imported"))
  testthat::expect_true(file.exists(file.path(imported,"index.html")))
  before<-tools::md5sum(list.files(imported,recursive=TRUE,full.names=TRUE))
  testthat::expect_identical(import_synopsis_staging(archive,root=file.path(root,"imported")),imported)
  testthat::expect_identical(tools::md5sum(names(before)),before)
  writeLines("wrong",paste0(archive,".sha256"))
  testthat::expect_error(import_synopsis_staging(archive,root=file.path(root,"blocked")),"checksum mismatch")
  testthat::expect_false(dir.exists(file.path(root,"blocked")))
})
testthat::test_that("tar links and traversal entries are rejected", {
  root<-tempfile("synopsis-tar-test-");dir.create(root);withr::defer(unlink(root,recursive=TRUE))
  dir.create(file.path(root,"viewer"));writeLines("fixture",file.path(root,"viewer/index.html"))
  archive<-file.path(root,"good.tar.gz");synopsis_stage_fixture_tar(file.path(root,"viewer"),archive)
  con<-gzfile(archive,"rb");bytes<-readBin(con,"raw",n=1e6);close(con)
  mutate<-function(type=NULL,name=NULL) {
    value<-bytes
    if(!is.null(type))value[157]<-as.raw(type)
    if(!is.null(name)){value[1:100]<-as.raw(0);value[seq_len(nchar(name))]<-charToRaw(name)}
    value[149:156]<-as.raw(32)
    value[149:156]<-c(charToRaw(sprintf("%06o",sum(as.integer(value[1:512])))),as.raw(0),as.raw(32))
    path<-file.path(root,"bad.tar.gz");output<-gzfile(path,"wb");writeBin(value,output);close(output);path
  }
  testthat::expect_error(synopsis_stage_unpack(mutate(type=50L),file.path(root,"link")),"Only regular files")
  testthat::expect_error(synopsis_stage_unpack(mutate(name="viewer/../../escape.html"),file.path(root,"escape")),"Unsafe or duplicate")
})
