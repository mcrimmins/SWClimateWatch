source("R/streamflow-expansion.R")
source("R/streamflow-roster.R")
expansion_seed_state <- function(from,to,id,backup) {
 marker<-paste0(from,".sha256")
 if(!file.exists(from)||!file.exists(marker)||!identical(readLines(marker,warn=FALSE),expansion_hash(from)))stop("Unverified imported state: ",id)
 x<-readRDS(from)
 if(!identical(x$id,id)||is.null(x$through)||is.na(as.Date(x$through)))stop("Imported state identity/date mismatch: ",id)
 if(file.exists(to)&&file.exists(paste0(to,".sha256"))&&identical(readLines(paste0(to,".sha256"),warn=FALSE),expansion_hash(to))){
  old<-readRDS(to)
  if(identical(old$id,id)&&!is.null(old$through)&&!is.na(as.Date(old$through))&&as.Date(old$through)>=as.Date(x$through)){
   if(!identical(old$series,x$series))stop("Newer existing state uses a different series; review before seeding: ",id)
   return("KEPT_NEWER_OR_EQUAL")
  }
 }
 for(f in c(to,paste0(to,".sha256")))if(file.exists(f))small_flow_copy(f,file.path(backup,basename(f)))
 small_flow_copy(from,to);small_flow_copy(marker,paste0(to,".sha256"));"SEEDED"
}
seed_streamflow_expansion_daily <- function() {
 source("R/streamflow-staging.R",local=TRUE);streamflow_staging_guard()
 source("R/streamflow-daily.R",local=TRUE)
 streamflow_snapshot_check(file.path(expansion_root(),"snapshot"),streamflow_active_sites("expanded42")$id)
 backup<-file.path(expansion_root(),"daily-seed-backups",format(Sys.time(),"%Y%m%dT%H%M%S"));rows<-list()
 pairs<-list(c(small_flow_paths()$raw,"data/raw/streamflow-pilot"),c(small_flow_paths()$statistics,"data/raw/streamflow-statistics"))
 for(pair in pairs)for(f in list.files(pair[1])){
  if(!grepl('^[a-f0-9]{64}[.]json([.]rds)?$',f))stop("Unexpected imported USGS cache filename.")
  target<-file.path(pair[2],f);if(!file.exists(target))small_flow_copy(file.path(pair[1],f),target)
 }
 for(id in expansion_review()$id){
  # Install missing new-site NOAA pairs only; never replace existing accepted references.
  for(ext in c(".json",".json.rds")){
   from<-file.path(small_flow_paths()$noaa,paste0(id,ext));to<-file.path("data/raw/nwps-flood-context",paste0(id,ext))
   if(!file.exists(from))stop("Missing reviewed NOAA reference seed: ",id)
   if(!file.exists(to))small_flow_copy(from,to)
  }
  from<-file.path(small_flow_root(),"expanded/state",paste0(id,".rds"));to<-file.path("data/diagnostics/streamflow-network-pilot/state",paste0(id,".rds"))
  result<-expansion_seed_state(from,to,id,backup)
  rows[[length(rows)+1L]]<-data.frame(id=id,status=result)
 }
 report<-do.call(rbind,rows);write.csv(report,file.path(expansion_root(),"daily-seed.csv"),row.names=FALSE)
 print(report,row.names=FALSE);message("Only the ten new gauge states and missing public caches were seeded. Existing 32-gauge state and dated releases were retained.")
 invisible(report)
}
check_streamflow_expansion_daily <- function(run_date=Sys.Date()) {
 if(Sys.getenv("SWC_STREAMFLOW_NETWORK")!="expanded42")stop("Verify this run with SWC_STREAMFLOW_NETWORK=expanded42.")
 source("R/streamflow-daily.R",local=TRUE);source("R/streamflow-flood-daily.R",local=TRUE)
 source("R/streamflow-network.R",local=TRUE)
 cutoff<-as.character(as.Date(run_date)-1L);ids<-streamflow_active_ids()
 status<-read.csv(file.path(streamflow_daily_root(),"workflow-status.csv"),stringsAsFactors=FALSE)
 last<-read.csv(file.path(streamflow_daily_root(),"candidate/last-run.csv"),stringsAsFactors=FALSE)
 if(nrow(status)!=1L||status$status!="READY"||status$gauges!=42L||status$cutoff!=cutoff||
    nrow(last)!=1L||last$cutoff!=cutoff||last$configured!=42L||last$built!=42L||!isTRUE(last$complete_source_refresh)||!isTRUE(last$within_runtime_target)||last$seconds>60||last$requests>60L||!streamflow_network_metadata_budget(last)||last$statistics_requests!=0L||last$bootstrap_gauges!=0L)stop("Expanded Streamflow did not pass the complete warm live daily target.")
 source_flow<-streamflow_verify_snapshot(file.path(streamflow_daily_root(),"release"))
 flood<-read.csv(file.path(flood_daily_root(),"workflow-status.csv"),stringsAsFactors=FALSE);validate_flood_run_status(flood,as.character(run_date))
 stopifnot(flood$gauges==42L,flood$daily_flow_cutoff==cutoff,flood$reference_refreshes<=6L)
 for(directory in c("site/daily-explorer","site/_site/daily-explorer")){
  connected<-jsonlite::read_json(file.path(directory,"connected/connected-release.json"))
  if(!isTRUE(connected$wildfire_enabled))stop("The shared wildfire/timeline context was not rebuilt in ",directory,". Enable SWC_WILDFIRE=true; do not accept old timeline counts.")
  widget<-file.path(directory,"connected/streamflow");p<-streamflow_snapshot_check(widget)
  stopifnot(p$cutoff==cutoff,setequal(vapply(p$gauges,`[[`,character(1),"id"),ids))
  manifest<-jsonlite::read_json(file.path(directory,"connected/streamflow-release.json"))
  stopifnot(manifest$gauges==42L,identical(manifest$network,"expanded42"))
  for(g in p$gauges){original<-Filter(function(x)x$id==g$id,source_flow$gauges)[[1]]
   if(expansion_hash(file.path(widget,g$hydrograph))!=expansion_hash(file.path(streamflow_daily_root(),"release",original$hydrograph)))stop("Published gauge rows differ from source: ",g$id)
  }
  # Recompute all retained daily regional denominators from published rows.
  by_date<-list()
  for(g in p$gauges)for(r in jsonlite::read_json(file.path(widget,g$hydrograph))$rows){
   v<-c(r$cfs,r$p10,r$p90);if(!isTRUE(r$history_supported)||length(v)!=3L||any(!is.finite(v)))next
   by_date[[r$date]]<-c(by_date[[r$date]],list(list(state=g$state,low=r$cfs<r$p10,high=r$cfs>r$p90)))
  }
  root<-file.path(directory,"connected");catalog<-jsonlite::read_json(file.path(root,"context-catalog.json"))
  stopifnot(catalog$flow_start==p$start,catalog$flow_end==p$cutoff)
  for(f in unlist(catalog$months,use.names=FALSE)){
   if(!grepl('^context/[0-9]{4}-[0-9]{2}[.]json$',f))stop("Unexpected daily activity context path.")
   for(day in jsonlite::read_json(file.path(root,f))$days)for(region in c("AZNM","AZ","NM")){
    gs<-Filter(function(g)region=="AZNM"||g$state==region,by_date[[day$date]]);shown<-day$flow[[region]]
    stopifnot(all(c("available","eligible","low","high")%in%names(shown)),length(shown$eligible)==1L,length(shown$low)==1L,length(shown$high)==1L)
    expected<-c(eligible=length(gs),low=sum(vapply(gs,`[[`,logical(1),"low")),high=sum(vapply(gs,`[[`,logical(1),"high")))
    actual<-unlist(shown[c("eligible","low","high")],use.names=TRUE)
    if(!identical(isTRUE(shown$available),day$date>=p$start&&day$date<=p$cutoff)||!all(actual==expected))stop("Timeline flow counts differ: ",directory,"; ",day$date,"; ",region,"; shown ",paste(names(actual),actual,collapse=", "),"; expected ",paste(names(expected),expected,collapse=", "),".")
   }
  }
 }
 print(status,row.names=FALSE);print(flood,row.names=FALSE)
 message("PASS: full 42-gauge live refresh, weekly NOAA reference budget, source/rendered rows and timeline populations match.")
 invisible(TRUE)
}
