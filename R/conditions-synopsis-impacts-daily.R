# Opt-in cached-source synopsis adapter and success-only daily history.
.synopsis_daily_source<-Filter(function(x)is.character(x)&&length(x)==1L&&grepl("conditions-synopsis-impacts-daily[.]R$",x),lapply(sys.frames(),function(f)f$ofile))
source(file.path(dirname(tail(.synopsis_daily_source,1)[[1]]),"conditions-synopsis-impacts-pilot.R"),local=TRUE)
rm(.synopsis_daily_source)
synopsis_daily_enabled <- function() identical(tolower(Sys.getenv("SWC_SYNOPSIS_IMPACTS","false")),"true")
synopsis_daily_guard <- function(destination) {
  pairs<-c("s3://cales-climate-reports/climate/watch-staging/"="/home/crimmins/.local/state/swclimatewatch-staging",
    "s3://cales-climate-reports/climate/watch/"="/home/crimmins/.local/state/swclimatewatch")
  if(!destination%in%names(pairs)||!identical(Sys.getenv("SWC_PRODUCTION_STATE_DIR"),unname(pairs[destination])))
    stop("Synopsis impacts require matching dedicated destination/state settings.")
  invisible(TRUE)
}
synopsis_daily_sources <- function(root=".") list(explorer=file.path(root,"site/daily-explorer"),
  flow=file.path(root,"data/diagnostics/streamflow-daily/release"),
  wildfire=file.path(root,"data/processed/wildfire-daily/release"))
synopsis_daily_case <- function(date,root=".",sources=synopsis_daily_sources(root)) {
  started<-proc.time()[["elapsed"]];files<-character();notes<-list()
  read<-function(path) {
    if(!file.exists(path)||file.info(path)$size>30e6)stop("Cached input missing or oversized.")
    files<<-unique(c(files,normalizePath(path,winslash="/",mustWork=TRUE)));impact_synopsis_read(path)
  }
  relative<-function(directory,path,seal=NULL) {
    if(!is.character(path)||length(path)!=1L||!grepl("^[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)*$",path)||
      any(strsplit(path,"/",fixed=TRUE)[[1L]]%in%c(".","..")))stop("Unsafe cached input path.")
    full<-file.path(directory,path)
    if(!is.null(seal)) {
      rows<-Filter(function(f)identical(f$path,path),seal)
      if(length(rows)!=1L||!file.exists(full)||digest::digest(file=full,algo="sha256",serialize=FALSE)!=rows[[1L]]$sha256)
        stop("Cached release checksum mismatch.")
    }
    read(full)
  }
  cache<-list(manifest=list(stale_dates=list()),report_days=list(),
    hazard=list(start="1900-01-01",end_exclusive="1900-01-01",events=list()),
    flow=list(gauges=list()),hydro=list(),fire=list(cases=list(),built_utc="Unavailable"),fire_cases=list())
  w<-impact_synopsis_window(date);begin<-impact_synopsis_stamp(w$start);end<-impact_synopsis_stamp(w$end_exclusive)
  attempt<-function(name,code)tryCatch({force(code);notes[[name]]<<-"CACHED"},error=function(e){notes[[name]]<<-"UNAVAILABLE"})
  attempt("reports",{
    m<-read(file.path(sources$explorer,"storm-reports-manifest.json"));days<-list()
    wanted<-as.character(seq(as.Date(begin),as.Date(end-1),by="day"))
    for(d in Filter(function(d)d$date%in%wanted,m$days)) {
      good<-d$status%in%c("READY","EMPTY")&&!d$date%in%unlist(m$stale_dates)
      x<-if(good)tryCatch({
        value<-relative(sources$explorer,d$path)
        p<-file.path(sources$explorer,d$path)
        if(!is.character(d$md5)||!file.exists(p)||unname(tools::md5sum(p))!=d$md5)stop("Report checksum mismatch.")
        if(value$date!=d$date)stop("Report date mismatch.");value
      },error=function(e)NULL)else NULL
      days[[d$date]]<-list(date=d$date,status=if(is.null(x))"UNAVAILABLE"else d$status,reports=if(is.null(x))list()else x$reports)
    }
    cache$manifest<-m;cache$report_days<-days
  })
  attempt("hazards",{
    status<-read(file.path(sources$explorer,"hazard-workflow-status.json"))
    if(!identical(status$status,"READY")||!identical(status$cutoff,as.character(date)))stop("Hazard cache is incomplete or older than the synopsis.")
    cache$hazard<-read(file.path(sources$explorer,"hazards/cases/explorer.json"))
  })
  attempt("flow",{
    seal<-read(file.path(sources$flow,"snapshot-seal.json"))
    p<-relative(sources$flow,"streamflow-data.json",seal)
    rows<-lapply(p$gauges,function(g)relative(sources$flow,g$hydrograph,seal))
    stopifnot(length(p$gauges)%in%c(32L,42L),!anyDuplicated(vapply(p$gauges,`[[`,character(1),"id")))
    for(i in seq_along(rows))stopifnot(rows[[i]]$id==p$gauges[[i]]$id)
    cache$flow<-p;cache$hydro<-rows
  })
  attempt("wildfire",{
    workflow_path<-file.path(root,"data/processed/wildfire-daily/workflow-status.csv")
    if(!file.exists(workflow_path))stop("Wildfire workflow status unavailable.")
    workflow<-utils::read.csv(workflow_path,stringsAsFactors=FALSE)
    files<-unique(c(files,normalizePath(workflow_path,winslash="/",mustWork=TRUE)))
    if(nrow(workflow)!=1L||workflow$status!="READY"||workflow$cutoff!=as.character(date))stop("Wildfire refresh is incomplete or older than the synopsis.")
    seal<-read(file.path(sources$wildfire,"release.json"))$files
    p<-relative(sources$wildfire,"wildfire-data.json",seal)
    cases<-Filter(function(c)isTRUE(as.POSIXct(c$start,tz="UTC")<end&&as.POSIXct(c$end_exclusive,tz="UTC")>begin),p$cases)
    if(!length(cases))stop("No matching wildfire interval.")
    intervals<-data.frame(start=vapply(cases,`[[`,character(1),"start"),end=vapply(cases,`[[`,character(1),"end_exclusive"))
    intervals<-intervals[order(intervals$start),];covered<-begin
    for(i in seq_len(nrow(intervals))) {
      a<-as.POSIXct(intervals$start[i],tz="UTC");b<-as.POSIXct(intervals$end[i],tz="UTC")
      if(a>covered)break
      if(b>covered)covered<-b
    }
    if(covered<end)stop("Wildfire interval has a coverage gap.")
    incidents<-unlist(lapply(cases,function(c)relative(sources$wildfire,c$data,seal)$incidents),recursive=FALSE)
    p$cases<-list(list(start=format(begin,"%Y-%m-%d %H:%M:%S",tz="UTC"),end_exclusive=format(end,"%Y-%m-%d %H:%M:%S",tz="UTC")))
    cache$fire<-p;cache$fire_cases<-list(list(incidents=incidents))
  })
  result<-impact_synopsis_case(cache,as.character(date),7L,label=paste("Impact evidence through",date))
  result$source_status<-notes
  # No source load failure is described as a zero-event observation.
  result$status<-if(result$reports$complete&&result$hazards$complete&&result$flow$eligible>0L&&result$wildfire$complete)"READY"else"PARTIAL"
  inputs<-data.frame(path=files,md5=unname(tools::md5sum(files)))
  list(case=result,inputs=inputs,seconds=proc.time()[["elapsed"]]-started,requests=0L)
}
synopsis_daily_impact_support <- function(impact,directory,site_base) {
  dir.create(directory,recursive=TRUE,showWarnings=FALSE)
  html<-impact_synopsis_html(list(cases=list(impact)))
  html<-gsub("Synopsis impact evidence[^<]*","Synopsis impact evidence",html)
  html<-gsub("Synopsis: extremes and impact evidence","Extremes and impact evidence",html,fixed=TRUE)
  html<-sub("Local cached-data review[^<]*</p>","Cached source records supporting the synopsis. Counts describe reports and incidents, not a regional severity ranking.</p>",html)
  html<-gsub("https://cales.arizona.edu/climate/watch/",site_base,html,fixed=TRUE)
  writeLines(html,file.path(directory,"index.html"),useBytes=TRUE)
  jsonlite::write_json(list(cases=list(impact)),file.path(directory,"evidence.json"),auto_unbox=TRUE,pretty=TRUE,null="null",na="null")
  utils::write.csv(data.frame(status=impact$status,date=impact$window$date,requests=0L),file.path(directory,"build-summary.csv"),row.names=FALSE)
}
synopsis_daily_impact_fragment <- function(impact,url) {
  esc<-impact_synopsis_escape
  bullets<-if(length(impact$selected))vapply(impact$selected,function(b)paste0('<li>',esc(b$text),
    ' <small><a href="',esc(paste0(url,"#",impact$window$date,"-",b$id)),'">Evidence and source record</a></small></li>'),character(1))else
      '<li>No supported impact highlight is selected; unavailable coverage does not establish quiet conditions.</li>'
  c(paste0('<section data-synopsis-impacts="true" data-impact-date="',esc(impact$window$date),'" data-impact-status="',esc(impact$status),'">'),
    '<h3>Reported extremes and impacts</h3>',paste0('<p><small>Seven-day window: ',esc(impact$window$start),' to ',esc(impact$window$end_exclusive),
      ' (end excluded). Streamflow refers to the endpoint calendar date. Archived records may include later revisions.</small></p>'),
    '<ul>',bullets,'</ul>',paste0('<details><summary>Impact coverage and timing</summary><p>',
      if(impact$reports$complete)paste(impact$reports$count,"storm reports; complete cached window.")else"Storm-report coverage incomplete; report highlights withheld."," ",
      if(impact$hazards$complete)paste(impact$hazards$count,"unique archived NWS hazards; these are not observed impacts.")else"NWS hazard coverage incomplete or unavailable."," ",
      if(impact$flow$eligible>0L)paste(impact$flow$eligible,"of",impact$flow$configured,"gauges support endpoint historical comparisons.")else"Endpoint streamflow comparison unavailable; this does not mean zero flow."," ",
      if(impact$wildfire$complete)"Wildfire incident coverage available; latest acreage is not period burned area."else"Wildfire coverage incomplete or unavailable; no inactivity claim.",
      '</p><a href="',esc(url),'">Full supporting evidence</a></details></section>'))
}
synopsis_daily_catalog <- function(prior) if(is.list(prior$history_catalog))prior$history_catalog else list()
synopsis_daily_menu <- function(catalog,today,site_base,current=NULL) {
  esc<-impact_synopsis_escape;dates<-as.character(as.Date(today)-0:6)
  c('<details data-synopsis-history="true"><summary>Last seven days of synopsis</summary><ul>',vapply(dates,function(d){
    row<-Filter(function(x)identical(x$publication_date,d),catalog)
    if(!is.null(current)&&identical(current$publication_date,d))row<-list(current)
    if(!length(row))return(paste0('<li>',d,' — no saved publication</li>'))
    row<-tail(row,1L)[[1L]]
    paste0('<li><a href="',esc(paste0(site_base,row$path)),'">',d,if(!is.null(current)&&identical(row$id,current$id))' — current synopsis'else'',
      '</a> <small>(data through ',esc(row$snapshot_date),')</small></li>')},character(1)),'</ul><p><small>Saved daily publications; data cutoff dates can lag publication dates. Missing days are not filled with reconstructed synopses.</small></p></details>')
}
synopsis_daily_due <- function(destination,today=Sys.Date(),root=".") {
  if(!synopsis_daily_enabled())return(FALSE)
  synopsis_daily_guard(destination)
  key<-substr(digest::digest(destination,algo="sha256"),1L,12L)
  path<-file.path(root,"data/diagnostics/conditions-synopsis/publication",key,"last-success.rds")
  prior<-if(file.exists(path))readRDS(path)else NULL
  !isTRUE(prior$impacts_enabled)||!any(vapply(synopsis_daily_catalog(prior),function(x)identical(x$publication_date,as.character(today)),logical(1)))
}
synopsis_daily_files <- function(root,relative) data.frame(path=relative,md5=unname(tools::md5sum(file.path(root,"site",relative))))
synopsis_daily_save_success <- function(value,path) {
  dir.create(dirname(path),recursive=TRUE,showWarnings=FALSE)
  temporary<-tempfile("synopsis-success-",tmpdir=dirname(path));on.exit(unlink(temporary),add=TRUE)
  saveRDS(value,temporary)
  # One record commits comparison state and history together. Keep a recovery copy.
  backup<-paste0(path,".previous")
  if(file.exists(path)&&!file.copy(path,backup,overwrite=TRUE))stop("Cannot preserve synopsis success state.")
  if(.Platform$OS.type=="windows"&&file.exists(path)) {
    if(!file.copy(temporary,path,overwrite=TRUE))stop("Cannot record synopsis success.")
  } else if(!file.rename(temporary,path))stop("Cannot record synopsis success.")
  invisible(TRUE)
}
