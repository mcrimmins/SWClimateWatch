# Opt-in operational wildfire cache. Downloads only occur in update_wildfire_daily().
source("R/wildfire-staging.R")
wildfire_daily_enabled <- function() identical(tolower(Sys.getenv("SWC_WILDFIRE")),"true")
wildfire_daily_root <- function() "data/processed/wildfire-daily"
wildfire_daily_guard <- function(){
 if(any(tolower(Sys.getenv(c("SWC_DAILY_CONNECTED","SWC_STREAMFLOW","SWC_STORM_REPORTS","SWC_NWS_HAZARDS")))!="true"))stop("Wildfire requires connected Explorer, Streamflow, storm reports and NWS hazards.")
 source("R/daily-explorer-connected-publication.R",local=TRUE);connected_publication_guard()
}
wildfire_daily_dates <- function(directory="site/daily-explorer"){
 current<-jsonlite::read_json(file.path(directory,"daily-data.json"));dates<-vapply(current$days,`[[`,character(1),"date")
 for(y in c(2025L,2026L)){
  p<-jsonlite::read_json(file.path(directory,"archive",paste0("wy",y),"archive-catalog.json"))
  dates<-c(dates,unlist(lapply(p$months,`[[`,"dates"),use.names=FALSE))
 }
 sort(unique(dates))
}
wildfire_daily_request_limit <- function() 16L
wildfire_daily_context <- function(download,active,pending=character(),now=Sys.time(),max_requests=wildfire_daily_request_limit()){
 if(length(max_requests)!=1L||!is.numeric(max_requests)||!is.finite(max_requests)||max_requests!=floor(max_requests)||max_requests<1L||max_requests>wildfire_daily_request_limit())stop("Wildfire daily request budget must be an integer from 1-",wildfire_daily_request_limit(),".")
 ctx<-wildfire_context(download,FALSE);ctx$max_requests<-as.integer(max_requests);ctx$timeout<-20;ctx$pending<-pending;ctx$retry_start<-pending
 ctx$policy<-function(key,valid,meta){
  if(!download)return(valid)
  if(!valid)return(FALSE)
  if(!identical(ctx$case_id,active))return(TRUE)
  fetched<-as.POSIXct(meta$fetched_utc,format="%Y-%m-%dT%H:%M:%SZ",tz="UTC")
  fresh<-length(fetched)==1L&&!is.na(fetched)&&fetched<=now&&as.numeric(difftime(now,fetched,units="hours"))<12
  if(length(ctx$retry_start)&&!key%in%ctx$retry_start&&!fresh){
   # Reserve room for queued queries that occur later in the traversal, but use
   # spare capacity for stale inputs too. Deferring every other stale input can
   # otherwise alternate retry queues forever on once-daily runs.
   reserved<-length(setdiff(ctx$retry_start,ctx$seen))
   if(ctx$requests+reserved>=ctx$max_requests){ctx$pending<-union(ctx$pending,key);return(TRUE)}
  }
  if(key%in%ctx$retry_start)return(FALSE)
  fresh
 }
 ctx
}
validate_wildfire_daily_status <- function(s,run_date){
 required<-c("status","mode","run_date","requests","retry_pending")
 if(!is.data.frame(s)||nrow(s)!=1L||!all(required%in%names(s))||
    !isTRUE(s$status=="READY")||!isTRUE(s$mode=="live")||!isTRUE(s$run_date==as.character(run_date))||
    !is.numeric(s$requests)||!is.finite(s$requests)||s$requests<0||s$requests!=floor(s$requests)||s$requests>wildfire_daily_request_limit()||
    !isTRUE(s$retry_pending==0L))stop("A completed READY wildfire refresh for this run date within the ",wildfire_daily_request_limit(),"-request budget is required.")
 invisible(TRUE)
}
update_wildfire_daily <- function(today=Sys.Date(),download=TRUE,root=wildfire_daily_root(),dates=NULL,prepare=NULL){
 if(!wildfire_daily_enabled())return(list(status="DISABLED"))
 wildfire_daily_guard();started<-Sys.time();dir.create(root,recursive=TRUE,showWarnings=FALSE)
 if(is.null(dates))dates<-wildfire_daily_dates()
 cases<-wildfire_explorer_cases(dates);cutoff<-max(dates);queue<-file.path(root,"retry-pending.rds")
 pending<-if(file.exists(queue))readRDS(queue)else character();ctx<-wildfire_daily_context(download,tail(cases$id,1),pending)
 on.exit(saveRDS(intersect(ctx$pending,ctx$seen),queue),add=TRUE)
 release<-file.path(root,"release");error<-""
 if(is.null(prepare))prepare<-function()build_wildfire_pilot(download=download,cases=cases,root="data/diagnostics/wildfire-daily-candidate",context=ctx,retain_work=FALSE)
 result<-tryCatch({
  built<-prepare();ctx$pending<-intersect(ctx$pending,ctx$seen);validate_wildfire_pilot(built$directory)
  p<-jsonlite::read_json(file.path(built$directory,"wildfire-data.json"))
  if(!identical(vapply(p$cases,`[[`,character(1),"id"),cases$id)||!identical(vapply(p$cases,`[[`,character(1),"start"),cases$start)||!identical(vapply(p$cases,`[[`,character(1),"end_exclusive"),cases$end_exclusive))stop("Wildfire source windows differ from requested Explorer dates.")
  candidate<-file.path(root,"candidate");dir.create(candidate,recursive=TRUE,showWarnings=FALSE)
  for(f in list.files(built$directory,recursive=TRUE))wildfire_copy(file.path(built$directory,f),file.path(candidate,f))
  wildfire_json(list(cutoff=cutoff,run_date=as.character(today)),file.path(candidate,"daily-source.json"));wildfire_seal(candidate);validate_wildfire_pilot(candidate)
  previous<-file.path(root,"previous");if(dir.exists(previous)){
   boundary<-paste0(normalizePath(root,winslash="/",mustWork=TRUE),"/")
   target<-normalizePath(previous,winslash="/",mustWork=TRUE)
   if(!startsWith(target,boundary)||basename(target)!="previous")stop("Unsafe previous wildfire cache directory.")
   unlink(target,recursive=TRUE)
  }
  if(dir.exists(release)&&!file.rename(release,previous))stop("Cannot preserve previous wildfire snapshot.")
  if(!file.rename(candidate,release)){if(dir.exists(previous))file.rename(previous,release);stop("Cannot promote verified wildfire snapshot.")}
  list(status=if(length(ctx$pending))"PARTIAL"else"READY",cutoff=cutoff)
 },error=function(e){error<<-conditionMessage(e);verified<-tryCatch({if(!file.exists(file.path(release,"release.json")))stop("No verified snapshot.");validate_wildfire_pilot(release);jsonlite::read_json(file.path(release,"daily-source.json"))},error=function(e)NULL)
  list(status=if(is.null(verified))"UNAVAILABLE"else"PARTIAL",cutoff=if(is.null(verified))NA_character_ else verified$cutoff)
 })
 result$mode<-if(download)"live"else"cache";result$run_date<-as.character(today);result$requested_cutoff<-cutoff;result$requests<-ctx$requests;result$retry_pending<-max(length(ctx$pending),as.integer(nzchar(error)));result$error<-error
 result$seconds<-as.numeric(difftime(Sys.time(),started,units="secs"));result$checked_utc<-wildfire_utc()
 write.csv(as.data.frame(result),file.path(root,"workflow-status.csv"),row.names=FALSE,na="")
 message(sprintf("Wildfire: %s through %s; %d requests; %d retries pending (%.1fs). %s",result$status,result$cutoff,result$requests,result$retry_pending,result$seconds,error))
 result
}
stage_wildfire_connected <- function(output){
 wildfire_daily_guard();release<-file.path(wildfire_daily_root(),"release");validate_wildfire_pilot(release)
 status<-read.csv(file.path(wildfire_daily_root(),"workflow-status.csv"),stringsAsFactors=FALSE)
 if(nrow(status)!=1L||!status$status%in%c("READY","PARTIAL"))stop("Verified wildfire daily snapshot required before publication.")
 widget<-file.path(output,"wildfire");for(f in list.files(release,recursive=TRUE))wildfire_copy(file.path(release,f),file.path(widget,f))
 wildfire_assets(widget);wildfire_copy("scripts/wildfire-assets/wildfire-shared.js",file.path(widget,"wildfire-shared.js"))
 html<-wildfire_read(file.path(widget,"index.html"));html<-sub('<script src="wildfire.js"></script>','<script src="wildfire.js"></script><script src="wildfire-shared.js"></script>',html,fixed=TRUE);writeBin(charToRaw(html),file.path(widget,"index.html"));wildfire_seal(widget)
 for(f in c("explorer-context.js","explorer-context.css"))wildfire_copy(file.path("scripts/wildfire-assets",f),file.path(output,f))
 for(f in wildfire_timeline_assets())wildfire_copy(f,file.path(output,"timeline-ui",basename(f)))
 notice<-if(status$status=="PARTIAL")paste0('<p role="status">Wildfire refresh incomplete. Verified snapshot through ',status$cutoff,'. Missing coverage remains unavailable; retries resume on the next daily run.</p>')else""
 panel<-paste0('<details id="wildfire-panel" class="card"><summary>Wildfire events</summary>',notice,'<p class="muted small" id="wildfire-shared-caption"></p><iframe id="wildfire-frame" title="Wildfire map, activity filters, incident table and details" style="width:100%;height:1700px;border:0" loading="lazy"></iframe></details>')
 writeLines(panel,file.path(output,"wildfire-panel.html"),useBytes=TRUE)
 catalog<-jsonlite::read_json(file.path(output,"connected-catalog.json"));dates<-sort(unique(unlist(lapply(catalog$months,`[[`,"dates"),use.names=FALSE)))
 wildfire_explorer_summary(widget,dates,file.path(output,"streamflow"),file.path(output,"context"))
 base<-if(grepl('watch-staging/$',Sys.getenv("SWC_S3_DESTINATION")))"/climate/watch-staging/daily-explorer/"else"/climate/watch/daily-explorer/"
 pages<-wildfire_stage_pages(output,output,base=base,entry="connected")
 wildfire_json(list(schema_version=1L,status=status$status,cutoff=status$cutoff,requested_cutoff=max(dates),run_date=status$run_date,dates=length(dates),pages=pages),file.path(output,"wildfire-release.json"))
 # Return all changed files to the owning connected seal, including refreshed HTML.
 unique(c(pages,"wildfire-release.json","wildfire-panel.html","context-catalog.json","explorer-context.js","explorer-context.css",paste0("wildfire/",list.files(widget,recursive=TRUE)),paste0("context/",list.files(file.path(output,"context"),recursive=TRUE)),paste0("timeline-ui/",list.files(file.path(output,"timeline-ui"))),list.files(output,pattern="wildfire-centered[.]js$",recursive=TRUE)))
}
validate_wildfire_connected <- function(directory){
 root<-file.path(directory,"connected");m<-jsonlite::read_json(file.path(root,"wildfire-release.json"));stopifnot(m$schema_version==1L,m$status%in%c("READY","PARTIAL"))
 p<-jsonlite::read_json(file.path(root,"connected-catalog.json"));stopifnot(identical(m$requested_cutoff,p$latest))
 for(f in wildfire_timeline_assets())if(!identical(wildfire_hash(f),wildfire_hash(file.path(root,"timeline-ui",basename(f)))))stop("Outdated connected timeline asset: ",f)
 for(page in setdiff(unlist(m$pages),"index.html")){
  html<-wildfire_read(file.path(root,page));for(hook in c('id="wildfire-panel"','class="event-row-labels"','timeline-ui/hazards-explorer.js','wildfire-centered.js','connected/explorer-context.js'))if(!grepl(hook,html,fixed=TRUE))stop("Missing operational wildfire layout: ",page," / ",hook)
 }
 validate_wildfire_pilot(file.path(root,"wildfire"));message("PASS: standard connected wildfire, reviewed row labels/hover assets and shared controls.");invisible(m)
}
