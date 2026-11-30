# Local overlay only: accepted archive images and operational site are read-only.
source("R/wildfire-pilot.R")
source("R/streamflow-explorer.R")
wildfire_explorer_root <- function()"data/diagnostics/daily-explorer-wildfire"
wildfire_explorer_dates <- function(){
  x<-jsonlite::read_json(file.path(connected_explorer_root(),"preview/connected-catalog.json"))
  sort(unique(unlist(lapply(x$months,`[[`,"dates"),use.names=FALSE)))
}
wildfire_explorer_cases <- function(dates) {
  years<-sort(unique(as.integer(substr(dates,1,4))+(as.integer(substr(dates,6,7))>=10L)))
  data.frame(id=paste0("wy",years),label=paste("WY",years),
    start=vapply(seq_along(years),function(i)as.character(as.Date(paste0(years[i]-1L,"-10-01"))-if(i==1L)30L else 0L),character(1)),
    end_exclusive=vapply(years,function(y)min(paste0(y,"-10-01"),as.character(as.Date(max(dates))+1L)),character(1)))
}
wildfire_explorer_pool <- function(directory) {
  catalog<-jsonlite::read_json(file.path(directory,"wildfire-data.json"));rows<-unlist(lapply(catalog$cases,function(c)jsonlite::read_json(file.path(directory,c$data))$incidents),recursive=FALSE)
  order<-order(vapply(rows,function(r)if(is.null(r$updated))""else r$updated,character(1)),decreasing=TRUE)
  rows<-rows[order];rows[!duplicated(vapply(rows,`[[`,character(1),"id"))]
}
wildfire_explorer_summary <- function(directory,dates,flow_dir,output) {
  rows<-wildfire_explorer_pool(directory)
  stamp<-function(r,k){x<-r[[k]];if(is.null(x))NA_real_ else as.numeric(as.POSIXct(x,tz="UTC",format="%Y-%m-%dT%H:%M:%SZ"))}
  discovered<-vapply(rows,stamp,numeric(1),"discovered");out<-vapply(rows,stamp,numeric(1),"out")
  state<-vapply(rows,`[[`,character(1),"state");wf<-vapply(rows,function(r)r$type=="WF",logical(1))
  valid<-is.finite(discovered)&(!is.finite(out)|out>=discovered)
  flow<-jsonlite::read_json(file.path(flow_dir,"streamflow-data.json"));flow_by_date<-list()
  for(g in flow$gauges){
    p<-jsonlite::read_json(file.path(flow_dir,g$hydrograph))
    for(r in p$rows){
      usable<-isTRUE(r$history_supported)&&!is.null(r$cfs)&&!is.null(r$p10)&&!is.null(r$p90)&&
        is.finite(r$cfs)&&is.finite(r$p10)&&is.finite(r$p90)
      if(!usable)next
      flow_by_date[[r$date]]<-c(flow_by_date[[r$date]],list(list(id=g$id,state=g$state,low=r$cfs<r$p10,high=r$cfs>r$p90)))
    }
  }
  catalog<-jsonlite::read_json(file.path(directory,"wildfire-data.json"))
  memberships<-lapply(catalog$cases,function(c)vapply(jsonlite::read_json(file.path(directory,c$data))$incidents,`[[`,character(1),"id"))
  identities<-vapply(rows,`[[`,character(1),"id")
  earliest<-min(vapply(catalog$cases,`[[`,character(1),"start"));latest<-max(vapply(catalog$cases,`[[`,character(1),"end_exclusive"))
  dir.create(output,recursive=TRUE,showWarnings=FALSE);months<-list()
  for(month in unique(substr(dates,1,7))){
    days<-list()
    for(date in dates[substr(dates,1,7)==month]){
      records<-list()
      for(timing in c("prism","utc"))for(n in c(1L,7L,30L)){
        end<-as.numeric(as.POSIXct(paste(date,if(timing=="prism")"12:00:00"else"00:00:00"),tz="UTC"))+if(timing=="utc")86400 else 0
        start<-end-n*86400
        used<-vapply(catalog$cases,function(c)as.numeric(as.POSIXct(c$start,tz="UTC"))<end&&as.numeric(as.POSIXct(c$end_exclusive,tz="UTC"))>start,logical(1))
        cohort<-identities%in%unlist(memberships[used],use.names=FALSE)
        covered<-start>=as.numeric(as.POSIXct(earliest,tz="UTC"))&&end<=as.numeric(as.POSIXct(latest,tz="UTC"))
        regions<-list()
        for(region in c("AZNM","AZ","NM")){
          base<-cohort&wf&(region=="AZNM"|state==region)&is.finite(discovered)&discovered<end&(discovered>=start|(is.finite(out)&out>=start))
          mask<-base&valid
          # Older missing-out-date records were never imported as assumed carry-ins.
          regions[[region]]<-list(new=sum(base&discovered>=start),ongoing=sum(mask&is.finite(out)&out>=end),
            out=sum(mask&is.finite(out)&out>=start&out<end),unknown=sum(mask&!is.finite(out)))
        }
        records[[paste(n,timing,sep="|")]]<-list(available=covered,regions=regions)
      }
      flows<-list()
      for(region in c("AZNM","AZ","NM")){
        gs<-Filter(function(g)region=="AZNM"||g$state==region,flow_by_date[[date]])
        flows[[region]]<-list(available=date>=flow$start&&date<=flow$cutoff,eligible=length(gs),
          low=sum(vapply(gs,`[[`,logical(1),"low")),high=sum(vapply(gs,`[[`,logical(1),"high")))
      }
      days[[length(days)+1L]]<-list(date=date,wildfire=records,flow=flows)
    }
    file<-paste0(month,".json");wildfire_json(list(days=days),file.path(output,file));months[[month]]<-paste0("context/",file)
  }
  wildfire_json(list(pilot="swc-wildfire-context",months=months,flow_start=flow$start,flow_end=flow$cutoff,
    wildfire_start=earliest,wildfire_end_exclusive=latest),file.path(dirname(output),"context-catalog.json"))
}
build_wildfire_explorer <- function(download=TRUE) {
  started<-Sys.time()
  source("scripts/load-daily-explorer-connected.R",local=FALSE)
  # Reuses hashes and immutable archive manifests; no PNG copies or source-map rebuilds.
  streamflow_explorer_sources()
  # Temporary guard values authorize cached local decoration only; no updater,
  # publication command or permanent environment file is invoked here.
  withr::with_envvar(c(SWC_STREAMFLOW="true",SWC_STREAMFLOW_FLOOD="true",SWC_DAILY_CONNECTED="true",
    SWC_DAILY_CONNECTED_STAGING="false",SWC_DAILY_WY2025_STAGING="false",SWC_DAILY_ARCHIVE_STAGING="false",
    SWC_S3_DESTINATION="s3://cales-climate-reports/climate/watch-staging/",
    SWC_PRODUCTION_STATE_DIR="/home/crimmins/.local/state/swclimatewatch-staging"),build_streamflow_explorer(flood_context=TRUE))
  dates<-wildfire_explorer_dates();root<-wildfire_explorer_root();dir.create(root,recursive=TRUE,showWarnings=FALSE)
  cases<-wildfire_explorer_cases(dates);prior<-file.path(root,"inputs/viewer")
  reuse<-!isTRUE(getOption("swc.wildfire.rebuild_inputs",FALSE))&&tryCatch({
    validate_wildfire_pilot(prior)
    c<-jsonlite::read_json(file.path(prior,"wildfire-data.json"))$cases
    identical(vapply(c,`[[`,character(1),"id"),cases$id)&&identical(vapply(c,`[[`,character(1),"start"),cases$start)&&
      identical(vapply(c,`[[`,character(1),"end_exclusive"),cases$end_exclusive)
  },error=function(e)FALSE)
  if(reuse){message("Reusing verified wildfire input bundles; rebuilding controls and compact summaries only.");built<-list(directory=prior)}
  else built<-build_wildfire_pilot(download=download,refresh=FALSE,cases=cases,root=paste0(root,"/inputs"))
  widget<-file.path(root,"wildfire");dir.create(widget,showWarnings=FALSE)
  for(f in list.files(built$directory,recursive=TRUE)){
    to<-file.path(widget,f);dir.create(dirname(to),recursive=TRUE,showWarnings=FALSE)
    if(!file.copy(file.path(built$directory,f),to,overwrite=TRUE))stop("Cannot copy local wildfire widget.")
  }
  wildfire_assets(widget)
  for(f in c("explorer-context.js","explorer-context.css","wildfire-shared.js")){
    target<-if(f=="wildfire-shared.js")file.path(widget,f)else file.path(root,f)
    file.copy(file.path("scripts/wildfire-assets",f),target,overwrite=TRUE)
  }
  html<-paste(readLines(file.path(widget,"index.html"),warn=FALSE,encoding="UTF-8"),collapse="\n")
  html<-sub('<script src="wildfire.js"></script>','<script src="wildfire.js"></script><script src="wildfire-shared.js"></script>',html,fixed=TRUE)
  writeLines(html,file.path(widget,"index.html"),useBytes=TRUE);wildfire_seal(widget)
  wildfire_explorer_summary(widget,dates,file.path(streamflow_explorer_root(),"streamflow"),file.path(root,"context"))
  panel<-paste0('<details id="wildfire-panel" class="card"><summary>Wildfire events</summary>',
    '<p class="muted small" id="wildfire-shared-caption">Uses the shared date, summary window, region and report timing. Sizes and footprints are latest archived records, not daily growth.</p>',
    '<iframe id="wildfire-frame" title="Wildfire map, activity filters, incident table and details" style="width:100%;height:1700px;border:0" loading="lazy"></iframe></details>')
  writeLines(panel,file.path(root,"wildfire-panel.html"),useBytes=TRUE)
  write.csv(data.frame(status="READY",dates=length(dates),latest=max(dates),wildfire_inputs_rebuilt=!reuse,
    source_requests=if(reuse)0L else built$summary$requests,archive_copies=0L,
    seconds=as.numeric(difftime(Sys.time(),started,units="secs"))),file.path(root,"build-summary.csv"),row.names=FALSE)
  files<-setdiff(list.files(root,recursive=TRUE),c("release.json",list.files(file.path(root,"inputs"),recursive=TRUE,full.names=FALSE)))
  files<-files[!startsWith(files,"inputs/")]
  wildfire_json(list(local_wildfire_explorer=TRUE,current_latest=max(dates),dates=length(dates),
    files=lapply(files,function(f)list(path=f,sha256=digest::digest(file=file.path(root,f),algo="sha256",serialize=FALSE)))),file.path(root,"release.json"))
  validate_wildfire_explorer()
}
validate_wildfire_explorer <- function(){
  root<-wildfire_explorer_root();m<-jsonlite::read_json(file.path(root,"release.json"))
  stopifnot(isTRUE(m$local_wildfire_explorer))
  for(f in m$files){
    if(!grepl("^[A-Za-z0-9_./-]+$",f$path)||any(strsplit(f$path,"/",fixed=TRUE)[[1]]%in%c(".","..")))stop("Unsafe local Explorer path.")
    if(!identical(f$sha256,digest::digest(file=file.path(root,f$path),algo="sha256",serialize=FALSE)))stop("Changed local wildfire asset: ",f$path)
  }
  validate_wildfire_pilot(file.path(root,"wildfire"));validate_streamflow_explorer();streamflow_explorer_sources()
  panel<-paste(readLines(file.path(root,"wildfire-panel.html"),warn=FALSE),collapse="")
  stopifnot(!grepl('<iframe[^>]* src=',panel),!grepl('<details[^>]* open',panel))
  print(data.frame(status="PASS",dates=m$dates,latest=m$current_latest,requests=0L,archive_copies=0L),row.names=FALSE)
  invisible(m)
}
# Apply display-only centering to the accepted client in memory. Summary windows
# in reports, hazards, fire and flow are deliberately unaffected.
wildfire_centered_client <- function(js){
  needle <- 'i - (monthly ? 29 : 3)'
  if(!grepl(needle,js,fixed=TRUE))stop("Centered-grid client hook missing.")
  js<-gsub(needle,'i - (monthly ? 14 : 3)',js,fixed=TRUE)
  js<-gsub('30 days ending','30 days around',js,fixed=TRUE)
  js<-gsub('shift(selectedDate,-29)','shift(selectedDate,-14)',js,fixed=TRUE)
  js<-gsub('${shortLabel(selectedDate)}. Uses built dates','${shortLabel(shift(selectedDate,15))}. Uses built dates',js,fixed=TRUE)
  js
}
wildfire_explorer_response <- function(req,sources=NULL){
  path<-tryCatch(utils::URLdecode(req$PATH_INFO),error=function(e)"")
  if(!req$REQUEST_METHOD%in%c("GET","HEAD"))return(list(status=405L,headers=list(),body="Read-only preview."))
  if(!grepl("^/[A-Za-z0-9_./-]*$",path)||any(strsplit(path,"/",fixed=TRUE)[[1]]%in%c(".","..")))return(list(status=400L,headers=list(),body="Invalid path."))
  relative<-sub("^/","",path)
  if(relative%in%c("explorer-context.js","explorer-context.css","context-catalog.json","release.json")||startsWith(relative,"wildfire/")||startsWith(relative,"context/")){
    f<-file.path(wildfire_explorer_root(),relative)
    if(!file.exists(f)||dir.exists(f))return(list(status=404L,headers=list(),body="Unavailable asset."))
    type<-switch(tools::file_ext(f),js="application/javascript",css="text/css",html="text/html",json="application/json",png="image/png",csv="text/csv","application/octet-stream")
    return(list(status=200L,headers=list("Content-Type"=paste0(type,"; charset=utf-8"),"Cache-Control"="no-store"),
      body=if(req$REQUEST_METHOD=="HEAD")raw()else readBin(f,"raw",n=file.info(f)$size)))
  }
  result<-streamflow_explorer_response(req,sources)
  if(result$status==200L&&req$REQUEST_METHOD=="GET"&&grepl('/explorer[.]js$',relative)){
    js<-if(is.raw(result$body))rawToChar(result$body)else result$body
    result$body<-charToRaw(wildfire_centered_client(js))
  }
  frame<-relative=="current/index.html"||grepl("^archive/wy[0-9]{4}/months/[0-9]{4}-[0-9]{2}/index[.]html$",relative)
  if(result$status==200L&&req$REQUEST_METHOD=="GET"&&(frame||relative%in%c("","index.html"))){
    html<-if(is.raw(result$body))rawToChar(result$body)else result$body
    if(frame){
      panel<-paste(readLines(file.path(wildfire_explorer_root(),"wildfire-panel.html"),warn=FALSE),collapse="\n")
      needle<-'<details id="storm-panel"';if(!grepl(needle,html,fixed=TRUE))stop("Wildfire section hook missing.")
      html<-sub(needle,paste0(panel,"\n",needle),html,fixed=TRUE,useBytes=TRUE)
    }
    html<-sub('</head>','<link rel="stylesheet" href="/explorer-context.css"><script src="/wildfire/wildfire-model.js"></script><script src="/explorer-context.js" defer></script></head>',html,fixed=TRUE,useBytes=TRUE)
    result$body<-charToRaw(html)
  }
  result
}
serve_wildfire_explorer <- function(port=8810L){
  source("scripts/load-daily-explorer-connected.R",local=FALSE);validate_wildfire_explorer();s<-streamflow_explorer_sources()
  httpuv::startServer("127.0.0.1",port,list(call=function(req)wildfire_explorer_response(req,s)))
}
