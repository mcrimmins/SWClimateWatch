# Bounded NOAA context for the existing Streamflow daily workflow.
source("R/streamflow-roster.R")
flood_daily_root <- function() "data/diagnostics/streamflow-flood-daily"
flood_daily_enabled <- function() identical(tolower(Sys.getenv("SWC_STREAMFLOW_FLOOD")),"true")
flood_check_run_date <- function(args=character(),today=Sys.Date()) {
  if(!length(args))return(as.character(as.Date(today)))
  if(length(args)!=2L||args[[1]]!="--run-date"||!grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$",args[[2]]))
    stop("Usage: Rscript scripts/check-streamflow-flood-daily.R [--run-date YYYY-MM-DD]")
  date<-tryCatch(as.Date(args[[2]],format="%Y-%m-%d"),error=function(e)as.Date(NA))
  if(is.na(date)||as.character(date)!=args[[2]]||date>as.Date(today))stop("Run date must be a valid completed/current calendar date.")
  as.character(date)
}
validate_flood_run_status <- function(status,run_date=as.character(Sys.Date())) {
  needed<-c("status","mode","run_date","requests")
  if(!is.data.frame(status)||nrow(status)!=1L||!all(needed%in%names(status))||anyNA(status[needed]))stop("Invalid flood workflow status report.")
  limit<-streamflow_flood_request_limit()
  if(status$status!="READY"||status$mode!="live"||!is.numeric(status$requests)||!is.finite(status$requests)||status$requests<1L||status$requests>limit)
    stop("A complete READY live flood refresh within the ",if(limit==6L)"six-request"else paste0(limit,"-request")," budget is required; inspect workflow-status.csv.")
  if(status$run_date!=run_date)stop("Flood report is for ",status$run_date,"; this check expects ",run_date,
    ". To verify that completed run, use --run-date ",status$run_date,". No new refresh has been performed.")
  invisible(TRUE)
}
flood_daily_guard <- function() {
  if(!identical(tolower(Sys.getenv("SWC_STREAMFLOW")),"true"))stop("Flood context requires Streamflow.")
  source("R/streamflow-daily.R",local=TRUE);streamflow_daily_guard()
}
flood_daily_inventory <- function(metrics,download=TRUE) {
  source("R/streamflow-flood-context.R",local=TRUE)
  cache<-"data/raw/nwps-flood-context";dir.create(cache,recursive=TRUE,showWarnings=FALSE)
  file<-file.path(cache,"regional-inventory.json");marker<-paste0(file,".rds")
  url<-"https://api.water.noaa.gov/nwps/v1/gauges?bbox.xmin=-115.1&bbox.ymin=31.0&bbox.xmax=-102.9&bbox.ymax=37.1&srid=EPSG_4326"
  meta<-if(file.exists(marker))tryCatch(readRDS(marker),error=function(e)NULL)else NULL
  verified<-file.exists(file)&&is.list(meta)&&identical(meta$url,url)&&identical(meta$sha256,digest::digest(file=file,algo="sha256",serialize=FALSE))
  error<-"";live<-FALSE
  if(download) {
    value<-tryCatch({
      left<-as.numeric(difftime(metrics$deadline,Sys.time(),units="secs"));if(left<=0)stop("NOAA source budget exhausted.")
      metrics$requests<-metrics$requests+1L
      response<-httr2::request(url)|>httr2::req_timeout(min(15,left))|>httr2::req_user_agent("SWClimateWatch-flood-context")|>httr2::req_perform()
      body<-httr2::resp_body_raw(response);metrics$bytes<-metrics$bytes+length(body)
      x<-jsonlite::fromJSON(rawToChar(body),simplifyVector=FALSE)
      ids<-vapply(x$gauges,function(g)flood_context_string(g$lid),character(1))
      if(!length(ids)||any(!grepl("^[A-Za-z0-9]{3,8}$",ids))||anyDuplicated(toupper(ids)))stop("Invalid NOAA regional gauge inventory.")
      writeBin(body,file);meta<-list(url=url,sha256=digest::digest(file=file,algo="sha256",serialize=FALSE),fetched_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC"))
      saveRDS(meta,marker);list(meta=meta)
    },error=function(e){error<<-conditionMessage(e);NULL})
    if(!is.null(value)){meta<-value$meta;verified<-TRUE;live<-TRUE}
  }
  if(!verified)stop(if(nzchar(error))error else "Verified NOAA inventory missing; seed the cache before enabling flood context.")
  age<-as.numeric(difftime(Sys.time(),as.POSIXct(meta$fetched_utc,format="%Y-%m-%dT%H:%M:%SZ",tz="UTC"),units="hours"))
  list(gauges=jsonlite::read_json(file)$gauges,fetched_utc=meta$fetched_utc,
    fresh=!nzchar(error)&&is.finite(age)&&age>=-1/6&&age<=24,live=live,error=error)
}
flood_daily_reference_age <- function(id,cache="data/raw/nwps-flood-context") {
  file<-file.path(cache,paste0(id,".json"));marker<-paste0(file,".rds")
  m<-if(file.exists(marker))tryCatch(readRDS(marker),error=function(e)NULL)else NULL
  if(!file.exists(file)||!is.list(m)||!identical(m$id,id)||!identical(m$sha256,digest::digest(file=file,algo="sha256",serialize=FALSE)))return(Inf)
  age<-as.numeric(difftime(Sys.time(),m$fetched_time,units="days"))
  if(length(age)!=1L||!is.finite(age)||age<0)Inf else age
}
flood_daily_remove_work <- function(directory) {
  if(!dir.exists(directory))return(invisible(NULL))
  base<-normalizePath(flood_daily_root(),winslash="/",mustWork=TRUE)
  target<-normalizePath(directory,winslash="/",mustWork=TRUE)
  if(!startsWith(target,paste0(base,"/"))||!basename(target)%in%c("candidate","previous"))stop("Unsafe flood work-directory removal.")
  unlink(target,recursive=TRUE)
}
validate_flood_daily_release <- function(directory=file.path(flood_daily_root(),"release"),ids=NULL) {
  m<-jsonlite::read_json(file.path(directory,"release.json"))
  if(m$schema_version!=1L||!isTRUE(m$operational)||!length(m$files))stop("Invalid daily flood release.")
  for(f in m$files){
    if(!grepl("^[A-Za-z0-9_./-]+$",f$path)||any(strsplit(f$path,"/",fixed=TRUE)[[1]]%in%c(".","..","")))stop("Unsafe daily flood path.")
    if(!identical(f$sha256,digest::digest(file=file.path(directory,f$path),algo="sha256",serialize=FALSE)))stop("Modified daily flood file: ",f$path)
  }
  p<-jsonlite::read_json(file.path(directory,"flood-context.json"));got<-vapply(p$gauges,`[[`,character(1),"id")
  if(is.null(ids)&&Sys.getenv("SWC_STREAMFLOW_NETWORK","regional32")=="expanded42")ids<-streamflow_active_ids()
  required<-if(is.null(ids))32L else length(ids)
  if(!isTRUE(p$operational)||p$schema_version!=1L||length(got)!=required||anyDuplicated(got))stop("Daily flood release requires ",required," distinct gauges.")
  if(!is.null(ids)&&!identical(sort(ids),sort(got)))stop("Daily flood release differs from Streamflow gauges.")
  invisible(p)
}
update_flood_context_daily <- function(today=Sys.Date(),download=TRUE,inventory_request=flood_daily_inventory,
    reference_request=NULL,network=file.path("data/diagnostics/streamflow-daily","release"),network_read=NULL,reference_age=flood_daily_reference_age) {
  if(!flood_daily_enabled())return(list(status="DISABLED"))
  flood_daily_guard();source("R/streamflow-flood-context.R",local=TRUE)
  root<-flood_daily_root();dir.create(root,recursive=TRUE,showWarnings=FALSE)
  started<-Sys.time();metrics<-new.env(parent=emptyenv());metrics$requests<-0L;metrics$bytes<-0;metrics$rows<-list();metrics$deadline<-started+30
  if(is.null(reference_request))reference_request<-function(g,refresh,metrics)flood_context_request(g$id,download=download&&refresh,refresh=download&&refresh,metrics=metrics)
  result<-tryCatch({
    source("R/streamflow-daily.R",local=TRUE)
    if(is.null(network_read))network_read<-streamflow_snapshot_check
    p<-network_read(network)
    inventory<-inventory_request(metrics,download)
    lids<-vapply(inventory$gauges,function(g)toupper(flood_context_string(g$lid)),character(1))
    if(anyDuplicated(lids))stop("Ambiguous NOAA inventory identifiers.")
    ages<-vapply(p$gauges,function(g)reference_age(g$id),numeric(1))
    # Five references for 32 sites, six for 42, maintaining the seven-day cycle.
    # Seed first so bootstrap is never on the daily path.
    due<-head(order(ages,decreasing=TRUE)[sort(ages,decreasing=TRUE)>=1],streamflow_reference_limit(length(p$gauges)))
    notes<-character();confirmed<-0L;inventory_matches<-0L
    rows<-lapply(seq_along(p$gauges),function(i){
      g<-p$gauges[[i]];response<-tryCatch(reference_request(g,i%in%due,metrics),error=function(e)list(status=0L,note=conditionMessage(e)))
      if(!response$status%in%c(200L,404L)){
        row<-flood_context_parse(g,list(status=404L,stale=TRUE,note="",fetched_utc=""));row$match<-"UNAVAILABLE";row$note<-response$note
        notes<<-c(notes,paste(g$id,response$note));return(row)
      }
      confirmed<<-confirmed+1L
      if(nzchar(response$note)||isTRUE(response$stale))notes<<-c(notes,paste(g$id,if(nzchar(response$note))response$note else "reference refresh overdue"))
      # The reference record's embedded status is discarded. Only the separately
      # dated, region-wide observed inventory supplies the observation snapshot.
      if(response$status==200L){
        response$data$status$observed<-NULL
        k<-match(toupper(flood_context_string(response$data$lid)),lids)
        candidate<-if(!is.na(k))inventory$gauges[[k]]else NULL
        agree<-!is.null(candidate)&&identical(g$state,flood_context_string(candidate$state$abbreviation))&&
          flood_context_distance(g$lat,g$lon,flood_context_number(candidate$latitude),flood_context_number(candidate$longitude))<=5
        if(agree)response$data$status$observed<-candidate$status$observed
      }
      row<-flood_context_parse(g,response)
      row$inventory_fetched_utc<-inventory$fetched_utc;row$stale_inventory<-!isTRUE(inventory$fresh)
      row$observed_usable<-isTRUE(row$observed_usable)&&isTRUE(inventory$fresh)
      if(row$match=="MATCHED"){
        if(exists("agree",inherits=FALSE)&&agree)inventory_matches<<-inventory_matches+1L else notes<<-c(notes,paste(g$id,"missing or mismatched observed inventory location"))
      }
      if(row$match=="MATCH_REVIEW")notes<<-c(notes,paste(g$id,row$note))
      row
    })
    if(!isTRUE(inventory$fresh))notes<-c(notes,if(nzchar(inventory$error))inventory$error else "NOAA observed inventory is stale")
    release<-file.path(root,"release")
    if(!dir.exists(release)&&confirmed!=length(p$gauges))stop("Initial flood release requires all configured reference responses. Import the seed cache, then retry.")
    status<-if(length(notes))"PARTIAL"else"READY"
    summary<-data.frame(status=status,mode=if(download)"live"else"cache_replay",run_date=as.character(as.Date(today)),
      daily_flow_cutoff=p$cutoff,gauges=length(p$gauges),matched=sum(vapply(rows,function(g)g$match=="MATCHED",logical(1))),
      thresholds=sum(vapply(rows,function(g)g$threshold_count>0,logical(1))),impacts=sum(vapply(rows,function(g)g$impact_count>0,logical(1))),
      inventory_matches=inventory_matches,reference_refreshes=sum(vapply(metrics$rows,function(r)!r$reused,logical(1))),
      requests=metrics$requests,download_bytes=metrics$bytes,seconds=as.numeric(difftime(Sys.time(),started,units="secs")),
      checked_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),error=paste(unique(notes),collapse=" | "))
    candidate<-file.path(root,"candidate");flood_daily_remove_work(candidate);dir.create(candidate)
    payload<-list(schema_version=1L,pilot="swc-flood-context",operational=TRUE,built_utc=summary$checked_utc,
      daily_flow_start=p$start,daily_flow_cutoff=p$cutoff,reference_cache_days=7L,observation_freshness_hours=24L,
      status=status,inventory_fetched_utc=inventory$fetched_utc,gauges=rows)
    jsonlite::write_json(payload,file.path(candidate,"flood-context.json"),auto_unbox=TRUE,na="null",null="null",digits=10,pretty=TRUE)
    availability<-do.call(rbind,lapply(rows,function(g)data.frame(id=g$id,name=g$name,state=g$state,match=g$match,lid=g$lid,
      thresholds=g$threshold_count,impacts=g$impact_count,observed_usable=g$observed_usable,note=g$note)))
    write.csv(availability,file.path(candidate,"availability.csv"),row.names=FALSE,na="")
    write.csv(summary,file.path(candidate,"build-summary.csv"),row.names=FALSE,na="")
    history<-file.path(root,"benchmark-history.csv");old<-if(file.exists(history))read.csv(history,stringsAsFactors=FALSE)else summary[FALSE,]
    write.csv(rbind(old,summary),file.path(candidate,"benchmark-history.csv"),row.names=FALSE,na="")
    files<-list.files(candidate)
    jsonlite::write_json(list(schema_version=1L,operational=TRUE,files=lapply(files,function(f)list(path=f,sha256=digest::digest(file=file.path(candidate,f),algo="sha256",serialize=FALSE)))),file.path(candidate,"release.json"),auto_unbox=TRUE,pretty=TRUE)
    validate_flood_daily_release(candidate,vapply(p$gauges,`[[`,character(1),"id"))
    previous<-file.path(root,"previous");flood_daily_remove_work(previous)
    if(dir.exists(release)&&!file.rename(release,previous))stop("Cannot preserve last verified flood release.")
    if(!file.rename(candidate,release)){if(dir.exists(previous))file.rename(previous,release);stop("Cannot promote flood release.")}
    file.copy(file.path(release,"benchmark-history.csv"),history,overwrite=TRUE)
    as.list(summary[1,,drop=FALSE])
  },error=function(e){
    retained<-tryCatch(validate_flood_daily_release(),error=function(e)NULL)
    list(status=if(is.null(retained))"UNAVAILABLE"else"PARTIAL",mode=if(download)"live"else"cache_replay",run_date=as.character(as.Date(today)),
      daily_flow_cutoff=if(is.null(retained))NA_character_ else retained$daily_flow_cutoff,gauges=if(is.null(retained))0L else length(retained$gauges),
      matched=if(is.null(retained))0L else sum(vapply(retained$gauges,function(g)g$match=="MATCHED",logical(1))),
      thresholds=if(is.null(retained))0L else sum(vapply(retained$gauges,function(g)g$threshold_count>0,logical(1))),
      impacts=if(is.null(retained))0L else sum(vapply(retained$gauges,function(g)g$impact_count>0,logical(1))),
      inventory_matches=0L,reference_refreshes=0L,requests=metrics$requests,download_bytes=metrics$bytes,
      seconds=as.numeric(difftime(Sys.time(),started,units="secs")),checked_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),error=conditionMessage(e))
  })
  write.csv(as.data.frame(result),file.path(root,"workflow-status.csv"),row.names=FALSE,na="")
  message(sprintf("Flood context: %s; %d gauges, %d matched; %d requests (%.1fs). %s",result$status,result$gauges,result$matched,result$requests,result$seconds,result$error))
  result
}
stage_flood_context_widget <- function(widget) {
  flood_daily_guard();source("R/streamflow-flood-context.R",local=TRUE)
  root<-file.path(flood_daily_root(),"release")
  p<-jsonlite::read_json(file.path(widget,"streamflow-data.json"));validate_flood_daily_release(root,vapply(p$gauges,`[[`,character(1),"id"))
  status<-read.csv(file.path(flood_daily_root(),"workflow-status.csv"),stringsAsFactors=FALSE)
  build_flood_context_viewer(network=widget,context_root=root,viewer=widget,operational=TRUE)
  if(status$status!="READY"){
    f<-file.path(widget,"flood-context.json");context<-jsonlite::read_json(f);context$status<-"PARTIAL"
    for(i in seq_along(context$gauges)){context$gauges[[i]]$observed_usable<-FALSE;context$gauges[[i]]$stale_inventory<-TRUE}
    jsonlite::write_json(context,f,auto_unbox=TRUE,na="null",null="null",digits=10)
  }
  validate_flood_context_viewer(widget,check_seal=FALSE)
  invisible(TRUE)
}
