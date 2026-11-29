# Transfer the accepted staging Streamflow baseline and source caches on the VM.
# Archive maps are already on production and are deliberately excluded.
source("R/streamflow-transfer.R")
streamflow_production_guard <- function() {
  if(!identical(normalizePath(".",winslash="/",mustWork=TRUE),"/home/crimmins/RProjects/SWClimateWatch")||
     !identical(Sys.getenv("SWC_S3_DESTINATION"),"s3://cales-climate-reports/climate/watch/")||
     !identical(Sys.getenv("SWC_PRODUCTION_STATE_DIR"),"/home/crimmins/.local/state/swclimatewatch"))stop("Production Streamflow promotion requires the dedicated production checkout, destination and state directory.")
  invisible(TRUE)
}
streamflow_production_seed_safe <- function(path) {
  is.character(path)&&length(path)==1L&&!is.na(path)&&grepl("^[A-Za-z0-9_./-]+$",path)&&
    !any(strsplit(path,"/",fixed=TRUE)[[1]]%in%c(".","..",""))&&
    (grepl("^data/raw/(streamflow-pilot|streamflow-statistics)/[a-f0-9]{64}[.]json([.]rds)?$",path)||
     grepl("^data/raw/nwps-flood-context/(USGS-[0-9]{8}|regional-inventory)[.]json([.]rds)?$",path)||
     grepl("^data/diagnostics/streamflow-network-pilot/state/USGS-[0-9]{8}[.]rds([.]sha256)?$",path)||
     grepl("^data/diagnostics/(streamflow-daily|streamflow-flood-daily)/release/[A-Za-z0-9_/-]+([.](json|csv|js|css|html|png|txt))?$",path)||
     path%in%c("data/diagnostics/streamflow-daily/workflow-status.csv","data/diagnostics/streamflow-flood-daily/workflow-status.csv"))
}
streamflow_release_commit <- function() {
  result<-system2("git",c("rev-parse","HEAD"),stdout=TRUE)
  if(length(result)!=1L||!grepl("^[a-f0-9]{40}$",result))stop("Cannot identify the current checkout commit.")
  result
}
export_streamflow_production_seed <- function() {
  source("R/streamflow-staging.R",local=TRUE);streamflow_staging_guard()
  source("R/streamflow-daily.R",local=TRUE);source("R/streamflow-flood-daily.R",local=TRUE)
  source("scripts/load-daily-explorer-connected.R",local=FALSE)
  source("R/daily-explorer-connected-staging.R",local=TRUE)
  flow<-streamflow_verify_snapshot(file.path(streamflow_daily_root(),"release"))
  flow_status<-read.csv(file.path(streamflow_daily_root(),"workflow-status.csv"),stringsAsFactors=FALSE)
  if(nrow(flow_status)!=1L||flow_status$status!="READY"||flow_status$cutoff!=flow$cutoff)stop("Staging Streamflow refresh is incomplete or differs from the accepted baseline.")
  for(g in flow$gauges){
    state<-file.path("data/diagnostics/streamflow-network-pilot/state",paste0(g$id,".rds"));marker<-paste0(state,".sha256")
    if(!file.exists(state)||!file.exists(marker)||!identical(readLines(marker,warn=FALSE),digest::digest(file=state,algo="sha256",serialize=FALSE)))stop("Missing or modified incremental USGS state: ",g$id)
    x<-readRDS(state)
    if(!identical(x$id,g$id)||x$through!=flow$cutoff)stop("Incremental USGS state differs from the accepted cutoff: ",g$id)
  }
  flood<-validate_flood_daily_release(ids=vapply(flow$gauges,`[[`,character(1),"id"))
  report<-read.csv(file.path(flood_daily_root(),"workflow-status.csv"),stringsAsFactors=FALSE)
  validate_flood_run_status(report,report$run_date)
  if(report$checked_utc!=flood$built_utc||flood$daily_flow_cutoff!=flow$cutoff)stop("Staging source releases do not match the completed refresh.")
  for(d in c("site/daily-explorer","site/_site/daily-explorer")){
    validate_connected_static(d);validate_streamflow_connected(d)
    m<-jsonlite::read_json(file.path(d,"connected/streamflow-release.json"))
    p<-jsonlite::read_json(file.path(d,"connected/streamflow/flood-context.json"))
    if(!isTRUE(m$flood_enabled)||m$cutoff!=flow$cutoff||p$built_utc!=flood$built_utc||p$status!="READY")stop("Accepted rendered Streamflow baseline differs from its source release.")
    years<-unlist(jsonlite::read_json(file.path(d,"connected/connected-release.json"))$archive_years)
    if(!identical(as.integer(years),c(2025L,2026L)))stop("Both staging archive years must be present.")
  }
  seals<-file.path(c("site/daily-explorer","site/_site/daily-explorer"),"connected/connected-release.json")
  if(length(unique(unname(tools::md5sum(seals))))!=1L)stop("Staging source and rendered seals differ.")
  roots<-c("data/raw/streamflow-pilot","data/raw/streamflow-statistics","data/raw/nwps-flood-context",
    "data/diagnostics/streamflow-network-pilot/state","data/diagnostics/streamflow-daily/release","data/diagnostics/streamflow-flood-daily/release")
  paths<-sort(unique(c(unlist(lapply(roots,list.files,recursive=TRUE,full.names=TRUE),use.names=FALSE),
    "data/diagnostics/streamflow-daily/workflow-status.csv","data/diagnostics/streamflow-flood-daily/workflow-status.csv")))
  if(!length(paths)||!all(vapply(paths,streamflow_production_seed_safe,logical(1)))||any(!file.exists(paths)))stop("Unsafe/incomplete production seed paths.")
  out<-"data/diagnostics/streamflow-production-transfer";dir.create(out,recursive=TRUE,showWarnings=FALSE)
  work<-tempfile("pack-",tmpdir=out);dir.create(work)
  files<-lapply(paths,function(p)list(path=p,bytes=unname(file.info(p)$size),sha256=digest::digest(file=p,algo="sha256",serialize=FALSE)))
  for(p in paths){dir.create(dirname(file.path(work,p)),recursive=TRUE,showWarnings=FALSE);if(!file.copy(p,file.path(work,p)))stop("Cannot copy production seed: ",p)}
  manifest<-list(schema_version=1L,kind="accepted-streamflow-production-seed",source_commit=streamflow_release_commit(),
    run_date=report$run_date,flow_cutoff=flow$cutoff,checked_utc=report$checked_utc,
    connected_sha256=digest::digest(file=seals[[1]],algo="sha256",serialize=FALSE),files=files)
  jsonlite::write_json(manifest,file.path(work,"production-seed.json"),auto_unbox=TRUE,pretty=TRUE)
  bundle<-file.path(normalizePath(out,winslash="/",mustWork=TRUE),"swc-streamflow-production.tar.gz")
  old<-getwd();on.exit(setwd(old),add=TRUE);setwd(work)
  utils::tar(bundle,files=c("production-seed.json",paths),compression="gzip",tar=streamflow_transfer_tar(),extra_flags="--format=ustar")
  setwd(old);writeLines(paste(digest::digest(file=bundle,algo="sha256",serialize=FALSE),basename(bundle),sep="  "),paste0(bundle,".sha256"))
  result<-verify_streamflow_production_seed(bundle)
  # Reject a changed source even if a job ignored the caller's staging lock.
  for(f in files)if(!identical(f$sha256,digest::digest(file=f$path,algo="sha256",serialize=FALSE)))stop("Staging source changed during export: ",f$path)
  message("Verified production seed: ",bundle)
  print(data.frame(status="VERIFIED",files=length(result$manifest$files),bytes=sum(vapply(files,`[[`,numeric(1),"bytes")),package_bytes=file.info(bundle)$size,run_date=report$run_date))
  invisible(bundle)
}
verify_streamflow_production_seed <- function(bundle) {
  bundle<-normalizePath(bundle,winslash="/",mustWork=TRUE)
  expected<-strsplit(readLines(paste0(bundle,".sha256"),warn=FALSE)[1],"[[:space:]]+")[[1]][1]
  if(!grepl("^[a-f0-9]{64}$",expected)||!identical(expected,digest::digest(file=bundle,algo="sha256",serialize=FALSE)))stop("Production seed checksum mismatch.")
  tar<-streamflow_transfer_tar();entries<-utils::untar(bundle,list=TRUE,tar=tar)
  if(anyDuplicated(entries)||!"production-seed.json"%in%entries||!all(vapply(setdiff(entries,"production-seed.json"),streamflow_production_seed_safe,logical(1))))stop("Unsafe production seed archive.")
  listing<-system2(tar,c("-tzvf",shQuote(bundle)),stdout=TRUE,stderr=TRUE)
  if((!is.null(attr(listing,"status"))&&attr(listing,"status")!=0L)||length(listing)!=length(entries)||any(!startsWith(listing,"-")))stop("Production seed must contain regular files only.")
  work<-tempfile("streamflow-production-seed-");dir.create(work);utils::untar(bundle,exdir=work,tar=tar)
  m<-jsonlite::read_json(file.path(work,"production-seed.json"));paths<-vapply(m$files,`[[`,character(1),"path")
  if(m$schema_version!=1L||m$kind!="accepted-streamflow-production-seed"||!grepl("^[a-f0-9]{40}$",m$source_commit)||
     anyDuplicated(paths)||!setequal(paths,setdiff(entries,"production-seed.json")))stop("Invalid production seed manifest.")
  for(f in m$files){
    if(!streamflow_production_seed_safe(f$path))stop("Unsafe production cache destination.")
    p<-file.path(work,f$path)
    if(!file.exists(p)||file.info(p)$isdir||file.info(p)$size!=f$bytes||!identical(f$sha256,digest::digest(file=p,algo="sha256",serialize=FALSE)))stop("Modified production seed file: ",f$path)
  }
  for(p in c("data/diagnostics/streamflow-daily/release/snapshot-seal.json","data/diagnostics/streamflow-flood-daily/release/release.json"))if(!p%in%paths)stop("Production seed lacks a verified baseline release.")
  source("R/streamflow-daily.R",local=TRUE);source("R/streamflow-flood-daily.R",local=TRUE)
  flow<-streamflow_verify_snapshot(file.path(work,"data/diagnostics/streamflow-daily/release"))
  flood<-validate_flood_daily_release(file.path(work,"data/diagnostics/streamflow-flood-daily/release"),vapply(flow$gauges,`[[`,character(1),"id"))
  if(flow$cutoff!=m$flow_cutoff||flood$built_utc!=m$checked_utc)stop("Production seed baseline differs from manifest.")
  invisible(list(directory=work,manifest=m))
}
import_streamflow_production_seed <- function(bundle) {
  streamflow_production_guard();seed<-verify_streamflow_production_seed(bundle);m<-seed$manifest
  if(!identical(streamflow_release_commit(),m$source_commit))stop("Production checkout does not match the staging seed commit.")
  path<-"data/diagnostics/streamflow-daily/workflow-status.csv"
  if(file.exists(path)){
    current<-read.csv(path,stringsAsFactors=FALSE)
    if(nrow(current)==1L&&!is.na(current$cutoff)&&current$cutoff>m$flow_cutoff)stop("Production has a newer Streamflow release. Do not import an older seed; use --cached after reviewing its status.")
  }
  backup<-file.path("data/diagnostics/streamflow-production-transfer/import-backups",format(Sys.time(),"%Y%m%dT%H%M%S"))
  copied<-0L;reused<-0L
  for(f in m$files){
    p<-f$path
    if(file.exists(p)&&identical(f$sha256,digest::digest(file=p,algo="sha256",serialize=FALSE))){reused<-reused+1L;next}
    if(file.exists(p)){b<-file.path(backup,p);dir.create(dirname(b),recursive=TRUE,showWarnings=FALSE);if(!file.copy(p,b))stop("Cannot preserve production cache: ",p)}
    dir.create(dirname(p),recursive=TRUE,showWarnings=FALSE)
    if(!file.copy(file.path(seed$directory,p),p,overwrite=TRUE))stop("Cannot import production cache: ",p)
    copied<-copied+1L
  }
  source("R/streamflow-daily.R",local=TRUE);source("R/streamflow-flood-daily.R",local=TRUE)
  streamflow_verify_snapshot(file.path(streamflow_daily_root(),"release"));validate_flood_daily_release()
  message("Production cache import: ",copied," copied, ",reused," reused; differing prior files preserved under ",backup)
  invisible(m)
}
