# Local-only NOAA NWPS reference assessment. No daily publisher or site writes.
flood_context_root <- function() "data/diagnostics/streamflow-flood-context"
flood_context_number <- function(x,nonnegative=FALSE) {
  if(!is.numeric(x)||length(x)!=1L||!is.finite(x)||x%in%c(-999,-9999,-99999,-999999)|| (nonnegative&&x<0))return(NA_real_)
  as.numeric(x)
}
flood_context_string <- function(x) if(is.character(x)&&length(x)==1L&&!is.na(x))x else ""
flood_context_flow <- function(x,unit) {
  x<-flood_context_number(x,TRUE);unit<-tolower(trimws(flood_context_string(unit)))
  if(!unit%in%c("cfs","kcfs"))return(NA_real_)
  x*if(unit=="kcfs")1000 else 1
}
flood_context_distance <- function(lat1,lon1,lat2,lon2) {
  x<-c(lat1,lon1,lat2,lon2)
  if(length(x)!=4L||any(!is.finite(x)))return(Inf)
  rad<-pi/180;a<-sin((lat2-lat1)*rad/2)^2+cos(lat1*rad)*cos(lat2*rad)*sin((lon2-lon1)*rad/2)^2
  6371*2*asin(min(1,sqrt(a)))
}
flood_context_request <- function(id,download=TRUE,refresh=FALSE,metrics,
    cache="data/raw/nwps-flood-context",max_age_days=7) {
  if(!grepl("^USGS-[0-9]{8}$",id))stop("Invalid USGS gauge ID.")
  dir.create(cache,recursive=TRUE,showWarnings=FALSE)
  file<-file.path(cache,paste0(id,".json"));marker<-paste0(file,".rds")
  meta<-if(file.exists(marker))tryCatch(readRDS(marker),error=function(e)NULL)else NULL
  url<-paste0("https://api.water.noaa.gov/nwps/v1/gauges/",sub("USGS-","",id,fixed=TRUE))
  verified<-file.exists(file)&&is.list(meta)&&identical(meta$id,id)&&identical(meta$url,url)&&
    identical(meta$sha256,digest::digest(file=file,algo="sha256",serialize=FALSE))&&meta$status%in%c(200L,404L)
  fresh<-verified&&as.numeric(difftime(Sys.time(),meta$fetched_time,units="days"))<=max_age_days
  reused<-verified&&!refresh;retained<-FALSE;note<-"";started<-Sys.time()
  if(download&&(refresh||!fresh)) {
    result<-tryCatch({
      remaining<-as.numeric(difftime(metrics$deadline,Sys.time(),units="secs"))
      if(metrics$requests>=32L||remaining<=0)stop("NWPS request/time budget reached; rerun to resume from cache.")
      metrics$requests<-metrics$requests+1L
      req<-httr2::request(url)|>httr2::req_timeout(min(15,remaining))|>
        httr2::req_user_agent("SWClimateWatch-local-flood-context-pilot")|>httr2::req_error(is_error=function(resp)FALSE)
      response<-httr2::req_perform(req);status<-httr2::resp_status(response)
      if(!status%in%c(200L,404L))stop("NOAA returned HTTP ",status,"; cached data will not be replaced.")
      body<-httr2::resp_body_raw(response);metrics$bytes<-metrics$bytes+length(body)
      value<-if(status==404L)list(unavailable=TRUE)else jsonlite::fromJSON(rawToChar(body),simplifyVector=FALSE)
      if(status==200L&&(!is.list(value)||is.null(value$usgsId)||is.null(value$lid)))stop("Unexpected NOAA gauge response.")
      tmp<-tempfile(tmpdir=cache);on.exit(unlink(tmp),add=TRUE)
      jsonlite::write_json(value,tmp,auto_unbox=TRUE,null="null",digits=12)
      if(!file.copy(tmp,file,overwrite=TRUE))stop("Cannot write NOAA gauge cache.")
      meta<-list(id=id,url=url,status=as.integer(status),fetched_time=Sys.time(),
        fetched_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),sha256=digest::digest(file=file,algo="sha256",serialize=FALSE))
      saveRDS(meta,marker);list(meta=meta)
    },error=function(e){note<<-conditionMessage(e);NULL})
    if(!is.null(result)){meta<-result$meta;verified<-TRUE;reused<-FALSE;fresh<-TRUE}
    else if(verified){retained<-TRUE;reused<-TRUE}
  }
  if(!verified)stop(if(nzchar(note))note else "Verified NOAA cache missing; allow downloads to assess this gauge.")
  metrics$rows[[length(metrics$rows)+1L]]<-data.frame(id=id,http_status=meta$status,reused=reused,
    retained_after_error=retained,reference_cache_fresh=fresh,cache_bytes=file.info(file)$size,
    seconds=as.numeric(difftime(Sys.time(),started,units="secs")),fetched_utc=meta$fetched_utc,note=note)
  list(data=if(meta$status==200L)jsonlite::read_json(file)else NULL,status=meta$status,
    fetched_utc=meta$fetched_utc,stale=!fresh||retained,note=note)
}
flood_context_parse <- function(g,response,now=Sys.time()) {
  row<-list(id=g$id,name=g$name,state=g$state,lat=g$lat,lon=g$lon,match="UNAVAILABLE",note=response$note,
    lid="",nwps_name="",source_url="",fetched_utc=response$fetched_utc,stale_reference=isTRUE(response$stale),
    threshold_count=0L,impact_count=0L,thresholds=list(),impacts=list(),stage_ft=NA_real_,flow_cfs=NA_real_,
    observed_time="",observed_age_hours=NA_real_,observed_usable=FALSE,source_category="",stage_thresholds_ordered=FALSE,
    flow_thresholds_ordered=FALSE,match_distance_km=NA_real_,stage_units="",flow_units="")
  if(response$status==404L){row$match<-"NO_NWPS_RECORD";row$note<-"NOAA returned no record for this USGS ID (may be absent or out of service).";return(row)}
  x<-response$data
  distance<-flood_context_distance(g$lat,g$lon,flood_context_number(x$latitude),flood_context_number(x$longitude))
  if(!identical(flood_context_string(x$usgsId),sub("USGS-","",g$id,fixed=TRUE))||
     !identical(flood_context_string(x$state$abbreviation),g$state)||distance>5||!grepl("^[A-Za-z0-9]{3,8}$",flood_context_string(x$lid))) {
    row$match<-"MATCH_REVIEW";row$note<-"USGS ID, state or coordinate agreement failed; thresholds and impacts withheld.";return(row)
  }
  row$match<-"MATCHED";row$match_distance_km<-distance;row$lid<-toupper(x$lid);row$nwps_name<-flood_context_string(x$name)
  row$source_url<-paste0("https://water.noaa.gov/gauges/",tolower(x$lid))
  if(isFALSE(x$inService$enabled)) {row$match<-"OUT_OF_SERVICE";row$note<-"NOAA marks this location out of service."}
  flood<-x$flood;row$stage_units<-flood_context_string(flood$stageUnits);row$flow_units<-flood_context_string(flood$flowUnits)
  stage_ok<-tolower(row$stage_units)=="ft"
  for(category in c("action","minor","moderate","major")){
    t<-flood$categories[[category]]
    row$thresholds[[length(row$thresholds)+1L]]<-list(category=category,
      stage_ft=if(stage_ok)flood_context_number(t$stage)else NA_real_,flow_cfs=flood_context_flow(t$flow,row$flow_units))
  }
  ordered<-function(field){v<-vapply(row$thresholds,`[[`,numeric(1),field);v<-v[is.finite(v)];length(v)>0L&&all(diff(v)>=0)}
  row$stage_thresholds_ordered<-ordered("stage_ft");row$flow_thresholds_ordered<-ordered("flow_cfs")
  if(!row$stage_thresholds_ordered)for(i in seq_along(row$thresholds))row$thresholds[[i]]$stage_ft<-NA_real_
  if(!row$flow_thresholds_ordered)for(i in seq_along(row$thresholds))row$thresholds[[i]]$flow_cfs<-NA_real_
  row$threshold_count<-sum(vapply(row$thresholds,function(t)is.finite(t$stage_ft)||is.finite(t$flow_cfs),logical(1)))
  for(impact in flood$impacts){
    statement<-trimws(flood_context_string(impact$statement));stage<-if(stage_ok)flood_context_number(impact$stage)else NA_real_
    if(nzchar(statement))row$impacts[[length(row$impacts)+1L]]<-list(stage_ft=stage,statement=statement)
  }
  if(length(row$impacts)){
    keys<-vapply(row$impacts,function(i)paste(i$stage_ft,i$statement),character(1));row$impacts<-row$impacts[!duplicated(keys)]
    row$impacts<-row$impacts[order(vapply(row$impacts,`[[`,numeric(1),"stage_ft"),na.last=TRUE)]
  }
  row$impact_count<-length(row$impacts)
  obs<-x$status$observed
  row$source_category<-flood_context_string(obs$floodCategory);row$observed_time<-flood_context_string(obs$validTime)
  for(prefix in c("primary","secondary")){
    unit<-tolower(flood_context_string(obs[[paste0(prefix,"Unit")]]));v<-obs[[prefix]]
    if(unit=="ft")row$stage_ft<-flood_context_number(v)
    if(unit%in%c("cfs","kcfs"))row$flow_cfs<-flood_context_flow(v,unit)
  }
  valid_time<-suppressWarnings(as.POSIXct(row$observed_time,format="%Y-%m-%dT%H:%M:%SZ",tz="UTC"))
  if(length(valid_time)==1L&&!is.na(valid_time))row$observed_age_hours<-as.numeric(difftime(now,valid_time,units="hours"))
  row$observed_usable<-row$match=="MATCHED"&&!row$stale_reference&&is.finite(row$observed_age_hours)&&row$observed_age_hours>=-1/6&&row$observed_age_hours<=24&&
    (is.finite(row$stage_ft)||is.finite(row$flow_cfs))
  row
}
assess_flood_context <- function(download=TRUE,refresh=FALSE,network="data/diagnostics/streamflow-network-pilot/viewer") {
  source("R/streamflow-daily.R",local=TRUE)
  p<-streamflow_snapshot_check(network);root<-flood_context_root();dir.create(root,recursive=TRUE,showWarnings=FALSE)
  started<-Sys.time();metrics<-new.env(parent=emptyenv());metrics$requests<-0L;metrics$bytes<-0;metrics$rows<-list();metrics$deadline<-started+120
  rows<-lapply(seq_along(p$gauges),function(i){g<-p$gauges[[i]];message("Flood context ",i,"/32: ",g$id)
    response<-tryCatch(flood_context_request(g$id,download,refresh,metrics),error=function(e)list(data=NULL,status=0L,fetched_utc="",stale=TRUE,note=conditionMessage(e)))
    if(response$status==0L)return(list(id=g$id,name=g$name,state=g$state,lat=g$lat,lon=g$lon,match="UNAVAILABLE",note=response$note,lid="",nwps_name="",source_url="",fetched_utc="",stale_reference=TRUE,threshold_count=0L,impact_count=0L,thresholds=list(),impacts=list(),observed_usable=FALSE))
    flood_context_parse(g,response)
  })
  lids<-vapply(rows,`[[`,character(1),"lid");duplicate<-nzchar(lids)&(duplicated(lids)|duplicated(lids,fromLast=TRUE))
  if(any(duplicate))stop("Multiple USGS gauges matched the same NOAA location; review crosswalk before building.")
  payload<-list(schema_version=1L,pilot="swc-flood-context",built_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),
    daily_flow_start=p$start,daily_flow_cutoff=p$cutoff,reference_cache_days=7L,observation_freshness_hours=24L,gauges=rows)
  jsonlite::write_json(payload,file.path(root,"flood-context.json"),auto_unbox=TRUE,na="null",null="null",digits=10,pretty=TRUE)
  assessment<-do.call(rbind,lapply(rows,function(r)data.frame(id=r$id,name=r$name,state=r$state,match=r$match,lid=r$lid,nwps_name=r$nwps_name,
    thresholds=r$threshold_count,impacts=r$impact_count,usable_observed_snapshot=r$observed_usable,stale_reference=r$stale_reference,fetched_utc=r$fetched_utc,note=r$note)))
  write.csv(assessment,file.path(root,"availability.csv"),row.names=FALSE,na="")
  if(length(metrics$rows))write.csv(do.call(rbind,metrics$rows),file.path(root,"requests.csv"),row.names=FALSE,na="")
  summary<-data.frame(mode=if(refresh)"live_refresh"else if(metrics$requests)"bootstrap_or_resume"else"cache_replay",gauges=32L,
    matched=sum(assessment$match=="MATCHED"),threshold_gauges=sum(assessment$thresholds>0),impact_gauges=sum(assessment$impacts>0),
    usable_observed_snapshots=sum(assessment$usable_observed_snapshot),unavailable=sum(assessment$match=="UNAVAILABLE"),
    requests=metrics$requests,download_bytes=metrics$bytes,seconds=as.numeric(difftime(Sys.time(),started,units="secs")))
  history<-file.path(root,"benchmark-history.csv");old<-if(file.exists(history))read.csv(history,stringsAsFactors=FALSE)else summary[FALSE,]
  write.csv(rbind(old,summary),history,row.names=FALSE);write.csv(summary,file.path(root,"build-summary.csv"),row.names=FALSE)
  print(summary,row.names=FALSE);invisible(list(payload=payload,availability=assessment,summary=summary))
}
build_flood_context_viewer <- function(network="data/diagnostics/streamflow-network-pilot/viewer",
    context_root=flood_context_root(),viewer=file.path(flood_context_root(),"viewer"),operational=FALSE,expected_ids=NULL) {
  root<-context_root
  source("R/streamflow-daily.R",local=TRUE);p<-streamflow_snapshot_check(network,expected_ids)
  context<-jsonlite::read_json(file.path(root,"flood-context.json"))
  if(!operational&&(!identical(context$daily_flow_cutoff,p$cutoff)||!identical(context$daily_flow_start,p$start)))stop("Daily-flow window changed; rerun the flood assessment before building.")
  if(!identical(sort(vapply(p$gauges,`[[`,character(1),"id")),sort(vapply(context$gauges,`[[`,character(1),"id"))))stop("Flood assessment differs from the 32-gauge network.")
  dir.create(viewer,recursive=TRUE,showWarnings=FALSE)
  if(!identical(normalizePath(network,winslash="/",mustWork=TRUE),normalizePath(viewer,winslash="/",mustWork=TRUE)))streamflow_copy_snapshot(network,viewer)
  for(f in c("index.html","streamflow.js","streamflow.css","streamflow-model.js","streamflow-explorer-model.js"))
    if(!file.copy(file.path("scripts/streamflow-assets",f),file.path(viewer,f),overwrite=TRUE))stop("Cannot copy streamflow UI.")
  for(f in c("flood-context.json","availability.csv","build-summary.csv","benchmark-history.csv"))file.copy(file.path(root,f),file.path(viewer,f),overwrite=TRUE)
  if(operational){
    context$daily_flow_cutoff<-p$cutoff;context$daily_flow_start<-p$start
    jsonlite::write_json(context,file.path(viewer,"flood-context.json"),auto_unbox=TRUE,na="null",null="null",digits=10)
  }
  for(f in list.files("scripts/streamflow-flood-assets"))file.copy(file.path("scripts/streamflow-flood-assets",f),file.path(viewer,f),overwrite=TRUE)
  js<-paste(readLines(file.path(viewer,"streamflow.js"),warn=FALSE,encoding="UTF-8"),collapse="\n")
  hook<-"state.selected=g;$('selected').hidden=false;"
  if(length(gregexpr(hook,js,fixed=TRUE)[[1]])!=1L||!grepl(hook,js,fixed=TRUE))stop("Review local gauge-selection hook.")
  js<-sub(hook,paste0(hook,"document.dispatchEvent(new CustomEvent('swc:flood-gauge-selection',{detail:{id:g.id}}));"),js,fixed=TRUE)
  listener<-"document.addEventListener('swc:flood-select',e=>{const g=p.gauges.find(g=>g.id===e.detail?.id);if(g){$('state').value='all';$('search').value='';render();choose(g,true);}});"
  js<-sub("}else{render();fit();}",paste0("}else{",listener,"render();fit();}"),js,fixed=TRUE)
  preferred<-Filter(function(g)g$match=="MATCHED"&&g$threshold_count>0&&g$impact_count>0,context$gauges)
  if(length(preferred))js<-sub("||state.shown[0];choose(selected);",paste0("||state.shown.find(g=>g.id==='",preferred[[1]]$id,"')||state.shown[0];choose(selected);"),js,fixed=TRUE)
  # Only the local pilot receives optional discharge reference overlays. Stage
  # values never enter this cfs axis, and daily values are not flood-classified.
  chart_hook<-"const plotted=[...values,...historical],max="
  if(!grepl(chart_hook,js,fixed=TRUE))stop("Review local hydrograph scale hook.")
  js<-sub(chart_hook,"const floodLevels=window.SWCFloodChart?.levels(state.selected.id)||[];const plotted=[...values,...historical,...floodLevels.map(t=>t.flow_cfs)],max=",js,fixed=TRUE)
  draw_hook<-"for(const segment of M.segments(rows))"
  overlay<-paste0("for(const level of floodLevels){const yy=y(level.flow_cfs);",
    "chart.append(svg('line',{x1:70,x2:895,y1:yy,y2:yy,stroke:level.color,'stroke-width':1.5,'stroke-dasharray':'7 4','data-flood-reference':'true'}));",
    "const label=svg('text',{x:890,y:yy-5,'text-anchor':'end','font-size':11,fill:level.color,'data-flood-reference':'true'});",
    "label.textContent=level.label+' '+M.format(level.flow_cfs)+' cfs';chart.append(label);}")
  if(!grepl(draw_hook,js,fixed=TRUE))stop("Review local hydrograph drawing hook.")
  js<-sub(draw_hook,paste0(overlay,draw_hook),js,fixed=TRUE)
  redraw<-"document.addEventListener('swc:flood-chart-change',()=>{if(state.selected&&state.cache.has(state.selected.id))draw();});"
  js<-sub(listener,paste0(listener,redraw),js,fixed=TRUE)
  date_hook<-"const valid=StreamflowExplorerModel.selection(s,range.start,range.end);"
  if(!grepl(date_hook,js,fixed=TRUE))stop("Review embedded flood date hook.")
  js<-sub(date_hook,paste0(date_hook,"document.dispatchEvent(new CustomEvent('swc:flood-date-selection',{detail:{date:s.date,currentDate:s.currentDate,valid:!!valid}}));"),js,fixed=TRUE)
  writeLines(js,file.path(viewer,"streamflow.js"),useBytes=TRUE)
  html<-paste(readLines(file.path(viewer,"index.html"),warn=FALSE,encoding="UTF-8"),collapse="\n")
  html<-sub("<title>[^<]*</title>","<title>Streamflow and flood context - Local pilot</title>",html)
  html<-sub("<h1>Arizona &amp; New Mexico streamflow</h1>","<h1>Streamflow and flood context</h1>",html,fixed=TRUE)
  html<-sub("<script src=\"streamflow.js\" defer></script>",'<link rel="stylesheet" href="flood-context.css"><script src="flood-model.js" defer></script><script src="flood-context.js" defer></script><script src="streamflow.js" defer></script>',html,fixed=TRUE)
  panel<-'<details id="flood-context" class="flood-context"><summary>Flood thresholds and potential impacts</summary><div id="flood-detail" aria-live="polite">Select a gauge to inspect NOAA flood context.</div></details>'
  panel_hook<-'<details><summary>Record and interpretation notes</summary>'
  if(!grepl(panel_hook,html,fixed=TRUE))stop("Review below-hydrograph flood section hook.")
  html<-sub(panel_hook,paste0(panel,panel_hook),html,fixed=TRUE)
  chart_tools<-'<div class="flood-chart-tools"><div class="flood-chart-help"><button type="button" id="flood-chart-button" aria-controls="flood-context" aria-describedby="flood-chart-tip">Flood references</button><div id="flood-chart-tip" role="tooltip" hidden></div></div><label id="flood-lines-control" hidden><input type="checkbox" id="flood-chart-lines">Show discharge reference lines</label><span id="flood-chart-note" class="muted"></span></div>'
  html<-sub('<div id="plot-area">',paste0(chart_tools,'<div id="plot-area">'),html,fixed=TRUE)
  assessment<-'<details id="flood-availability" class="card flood-availability"><summary>Flood-context availability across the network</summary><p id="flood-summary"></p><p class="muted">Select a gauge below to link its NOAA reference information with the USGS daily-flow hydrograph. The map colors above still represent historical daily-flow percentiles, not flood severity.</p><div class="table-scroll"><table><caption>Exact USGS-ID crosswalk to NOAA NWPS</caption><thead><tr><th>Gauge</th><th>NOAA match</th><th>Threshold levels</th><th>Impact descriptions</th><th>Snapshot</th></tr></thead><tbody id="flood-gauges"></tbody></table></div><p><a href="availability.csv">Download availability assessment</a> &middot; <a href="benchmark-history.csv">Download workload history</a></p></details>'
  html<-sub('<details class="card"><summary>Source coverage',paste0(assessment,'<details class="card"><summary>Source coverage'),html,fixed=TRUE)
  html<-sub('</header>',paste0('<p class="flood-note">Local review: NOAA flood context is a separately dated snapshot. USGS charts show daily mean discharge. This pilot is not a live warning service; use the NOAA gauge link for current forecasts and alerts.</p></header>'),html,fixed=TRUE)
  html<-sub("Flood stages, real-time observations and Daily Explorer integration remain separate development steps.","Flood context above is a separately dated NOAA reference snapshot. Daily Explorer integration remains a separate development step.",html,fixed=TRUE)
  writeLines(html,file.path(viewer,"index.html"),useBytes=TRUE)
  if(operational){
    unlink(file.path(viewer,"flood-release.json"))
    return(invisible(TRUE)) # The containing connected release seals all adapted files.
  }
  files<-setdiff(list.files(viewer,recursive=TRUE),"flood-release.json")
  release<-list(schema_version=1L,pilot=TRUE,files=lapply(files,function(f)list(path=f,sha256=digest::digest(file=file.path(viewer,f),algo="sha256",serialize=FALSE))))
  jsonlite::write_json(release,file.path(viewer,"flood-release.json"),auto_unbox=TRUE,pretty=TRUE)
  validate_flood_context_viewer(viewer,expected_ids=expected_ids)
}
validate_flood_context_viewer <- function(viewer=file.path(flood_context_root(),"viewer"),check_seal=TRUE,expected_ids=NULL) {
  if(check_seal){
  m<-jsonlite::read_json(file.path(viewer,"flood-release.json"))
  if(!isTRUE(m$pilot)||m$schema_version!=1L)stop("Not a flood-context pilot release.")
  for(f in m$files){
    if(!grepl("^[A-Za-z0-9_./-]+$",f$path)||any(strsplit(f$path,"/",fixed=TRUE)[[1]]%in%c(".","..","")))stop("Unsafe pilot path.")
    if(!identical(f$sha256,digest::digest(file=file.path(viewer,f$path),algo="sha256",serialize=FALSE)))stop("Modified flood pilot file: ",f$path)
  }
  }
  source("R/streamflow-daily.R",local=TRUE);p<-streamflow_snapshot_check(viewer,expected_ids)
  x<-jsonlite::read_json(file.path(viewer,"flood-context.json"))
  if(!identical(x$pilot,"swc-flood-context")||x$schema_version!=1L||!identical(x$daily_flow_cutoff,p$cutoff))stop("Flood context schema or daily-flow date differs.")
  if(!identical(sort(vapply(x$gauges,`[[`,character(1),"id")),sort(vapply(p$gauges,`[[`,character(1),"id"))))stop("Gauge crosswalk mismatch.")
  html<-paste(readLines(file.path(viewer,"index.html"),warn=FALSE,encoding="UTF-8"),collapse="\n")
  js<-paste(readLines(file.path(viewer,"streamflow.js"),warn=FALSE,encoding="UTF-8"),collapse="\n")
  for(hook in c('id="flood-context"','id="flood-gauges"'))if(!grepl(hook,html,fixed=TRUE))stop("Missing flood-context browser hook: ",hook)
  if(!grepl('src="flood-context([.]swc-[a-f0-9]{16})?[.]js"',html))stop("Missing versioned flood-context controller.")
  for(hook in c("swc:flood-select","swc:flood-gauge-selection"))if(!grepl(hook,js,fixed=TRUE))stop("Missing linked gauge controller hook: ",hook)
  if(!grepl('<details id="flood-context" class="flood-context"><summary>',html,fixed=TRUE)||
     regexpr('id="flood-context"',html,fixed=TRUE)<regexpr('id="chart"',html,fixed=TRUE))stop("Flood details must be below the hydrograph and collapsed by default.")
  if(!grepl('<details id="flood-availability" class="card flood-availability"><summary>',html,fixed=TRUE))stop("Flood availability must be a collapsed disclosure by default.")
  result<-data.frame(status="PASS",gauges=length(p$gauges),matches=sum(vapply(x$gauges,function(g)g$match=="MATCHED",logical(1))),
    thresholds=sum(vapply(x$gauges,function(g)g$threshold_count>0,logical(1))),impacts=sum(vapply(x$gauges,function(g)g$impact_count>0,logical(1))),
    viewer_bytes=sum(file.info(file.path(viewer,if(check_seal)vapply(m$files,`[[`,character(1),"path")else list.files(viewer,recursive=TRUE)))$size))
  print(result,row.names=FALSE);invisible(result)
}

# Measure a possible later daily strategy: one regional status inventory,
# with thresholds/impact text kept in the separately verified reference cache.
# This benchmark does not replace the pilot's assessed snapshot or enable a job.
benchmark_flood_context_inventory <- function(download=TRUE,refresh=TRUE) {
  root<-flood_context_root();p<-jsonlite::read_json(file.path(root,"flood-context.json"))
  cache<-"data/raw/nwps-flood-context";dir.create(cache,recursive=TRUE,showWarnings=FALSE)
  file<-file.path(cache,"regional-inventory.json");marker<-paste0(file,".rds")
  url<-"https://api.water.noaa.gov/nwps/v1/gauges?bbox.xmin=-115.1&bbox.ymin=31.0&bbox.xmax=-102.9&bbox.ymax=37.1&srid=EPSG_4326"
  meta<-if(file.exists(marker))tryCatch(readRDS(marker),error=function(e)NULL)else NULL
  verified<-file.exists(file)&&is.list(meta)&&identical(meta$url,url)&&identical(meta$sha256,digest::digest(file=file,algo="sha256",serialize=FALSE))
  started<-Sys.time();requests<-0L;bytes<-0L
  if(download&&(refresh||!verified)) {
    requests<-1L
    response<-httr2::request(url)|>httr2::req_timeout(30)|>httr2::req_user_agent("SWClimateWatch-local-flood-context-workload")|>httr2::req_perform()
    raw<-httr2::resp_body_raw(response);x<-jsonlite::fromJSON(rawToChar(raw),simplifyVector=FALSE)
    if(!is.list(x$gauges)||!length(x$gauges))stop("Regional NOAA inventory lacks gauges.")
    writeBin(raw,file);bytes<-length(raw)
    meta<-list(url=url,fetched_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),sha256=digest::digest(file=file,algo="sha256",serialize=FALSE))
    saveRDS(meta,marker);verified<-TRUE
  }
  if(!verified)stop("No verified inventory cache; allow the single benchmark request.")
  x<-jsonlite::read_json(file);lids<-vapply(x$gauges,function(g)toupper(flood_context_string(g$lid)),character(1))
  if(anyDuplicated(lids))stop("NOAA inventory has duplicate location IDs; do not select one arbitrarily.")
  coverage<-do.call(rbind,lapply(p$gauges,function(g){
    i<-match(g$lid,lids);matched<-g$match=="MATCHED"&&!is.na(i)
    candidate<-if(matched)x$gauges[[i]]else NULL
    identity<-matched&&identical(g$state,flood_context_string(candidate$state$abbreviation))&&
      flood_context_distance(g$lat,g$lon,flood_context_number(candidate$latitude),flood_context_number(candidate$longitude))<=5
    data.frame(id=g$id,lid=g$lid,verified_reference_match=g$match=="MATCHED",inventory_match=identity,
      observed_time=if(identity)flood_context_string(candidate$status$observed$validTime)else "")
  }))
  write.csv(coverage,file.path(root,"inventory-assessment.csv"),row.names=FALSE)
  result<-data.frame(mode=if(requests)"live_inventory"else"cached_inventory",requests=requests,download_bytes=bytes,
    reference_gauges=sum(coverage$verified_reference_match),inventory_matches=sum(coverage$inventory_match),
    seconds=as.numeric(difftime(Sys.time(),started,units="secs")),fetched_utc=meta$fetched_utc)
  write.csv(result,file.path(root,"inventory-workload.csv"),row.names=FALSE);print(result,row.names=FALSE)
  invisible(result)
}
