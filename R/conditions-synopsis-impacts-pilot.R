# Standalone cached-evidence review. Never sourced by the daily publisher.
impact_synopsis_read <- function(path) jsonlite::read_json(path, simplifyVector = FALSE)
impact_synopsis_num <- function(x) if(is.numeric(x)&&length(x)==1L&&is.finite(x)) x else NA_real_
impact_synopsis_stamp <- function(x) {
  if(!is.character(x)||length(x)!=1L) return(as.POSIXct(NA, tz="UTC"))
  as.POSIXct(x, format="%Y-%m-%dT%H:%M:%SZ", tz="UTC")
}
impact_synopsis_date_label <- function(x) {
  d<-as.Date(x)
  if(length(d)!=1L||is.na(d))return("date unavailable")
  months<-c("Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec")
  sprintf("%s %d, %s",months[as.integer(format(d,"%m"))],as.integer(format(d,"%d")),format(d,"%Y"))
}
impact_synopsis_time_label <- function(x) {
  t<-impact_synopsis_stamp(x)
  if(is.na(t))return("event time unavailable")
  paste(impact_synopsis_date_label(as.Date(t,tz="UTC")),"at",format(t,"%H:%M UTC",tz="UTC"))
}
impact_synopsis_window_label <- function(w) {
  sprintf("Summary covers %s through %s (%s days; starting time included, ending time excluded). Storm reports and wildfire discoveries use this precipitation-map window. Streamflow describes the USGS daily mean for %s. Archived records may include later revisions.",
    impact_synopsis_time_label(w$start),impact_synopsis_time_label(w$end_exclusive),w$days,impact_synopsis_date_label(w$date))
}
impact_synopsis_discovery_dates <- function(incidents) {
  dates<-sort(unique(vapply(incidents,function(r)format(impact_synopsis_stamp(r$discovered),"%Y-%m-%d",tz="UTC"),character(1))))
  dates<-dates[!is.na(dates)]
  if(!length(dates))return("discovery dates unavailable")
  paste0("discovery dates (UTC): ",paste(vapply(dates,impact_synopsis_date_label,character(1)),collapse="; "))
}
impact_synopsis_escape <- function(x) {
  x<-gsub("&","&amp;",as.character(x),fixed=TRUE)
  x<-gsub("<","&lt;",x,fixed=TRUE);x<-gsub(">","&gt;",x,fixed=TRUE)
  gsub('"',"&quot;",x,fixed=TRUE)
}
impact_synopsis_sources <- function() list(
  explorer="data/diagnostics/daily-explorer-wy2026/months/2026-09/viewer",
  quiet_explorer="data/diagnostics/daily-explorer-wy2025/months/2025-01/viewer",
  flow="data/diagnostics/streamflow-expansion/viewer/streamflow",
  wildfire="data/diagnostics/daily-explorer-wildfire/wildfire")

impact_synopsis_output <- function(directory) {
  root<-normalizePath("data/diagnostics",winslash="/",mustWork=TRUE)
  # Resolve the nearest existing ancestor before creating any directories.
  ancestor<-directory
  while(!dir.exists(ancestor)) {
    parent<-dirname(ancestor)
    if(identical(parent,ancestor))stop("Cannot resolve output directory.")
    ancestor<-parent
  }
  ancestor<-normalizePath(ancestor,winslash="/",mustWork=TRUE)
  if(ancestor!=root&&!startsWith(ancestor,paste0(root,"/")))stop("Pilot output must be under data/diagnostics.")
  dir.create(directory,recursive=TRUE,showWarnings=FALSE)
  out<-normalizePath(directory,winslash="/",mustWork=TRUE)
  if(!startsWith(out,paste0(root,"/"))) stop("Pilot output must be under data/diagnostics.")
  out
}

impact_synopsis_load <- function(sources=impact_synopsis_sources()) {
  used<-character()
  read<-function(path) {
    path<-normalizePath(path,winslash="/",mustWork=TRUE)
    if(file.info(path)$size>30e6)stop("Unexpectedly large evidence file: ",path)
    used<<-unique(c(used,path));impact_synopsis_read(path)
  }
  safe_read<-function(root,relative) {
    root<-normalizePath(root,winslash="/",mustWork=TRUE)
    path<-normalizePath(file.path(root,relative),winslash="/",mustWork=TRUE)
    if(!startsWith(path,paste0(root,"/")))stop("Unsafe source reference.")
    read(path)
  }
  manifest<-read(file.path(sources$explorer,"storm-reports-manifest.json"))
  report_days<-lapply(manifest$days,function(d) {
    if(!is.character(d$path))return(list(date=d$date,status="UNAVAILABLE",reports=list()))
    x<-safe_read(sources$explorer,d$path)
    if(!identical(x$date,d$date))stop("Report date differs from manifest.")
    if(is.character(d$md5)&&!identical(unname(tools::md5sum(file.path(sources$explorer,d$path))),d$md5))
      stop("Report checksum differs: ",d$date)
    list(date=d$date,status=d$status,reports=x$reports)
  })
  names(report_days)<-vapply(report_days,`[[`,character(1),"date")
  hazard<-read(file.path(sources$explorer,"hazards/cases/explorer.json"))
  flow<-read(file.path(sources$flow,"streamflow-data.json"))
  hydro<-lapply(flow$gauges,function(g)safe_read(sources$flow,g$hydrograph))
  fire<-read(file.path(sources$wildfire,"wildfire-data.json"))
  fire_cases<-lapply(fire$cases,function(c)safe_read(sources$wildfire,c$data))
  list(manifest=manifest,report_days=report_days,hazard=hazard,flow=flow,hydro=hydro,
    fire=fire,fire_cases=fire_cases,files=used)
}

impact_synopsis_window <- function(date,days=7L) {
  date<-as.Date(date)
  if(length(date)!=1L||is.na(date)||!days%in%c(1L,7L,30L))stop("Choose one endpoint and 1, 7 or 30 days.")
  end<-as.POSIXct(paste(date,"12:00:00"),tz="UTC")
  list(date=as.character(date),days=as.integer(days),start=format(end-days*86400,"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),
    end_exclusive=format(end,"%Y-%m-%dT%H:%M:%SZ",tz="UTC"))
}
impact_synopsis_reports <- function(cache,w) {
  start<-impact_synopsis_stamp(w$start);end<-impact_synopsis_stamp(w$end_exclusive)
  dates<-as.character(seq(as.Date(start),as.Date(end-1),by="day"))
  good<-vapply(dates,function(d){x<-cache$report_days[[d]]
    !is.null(x)&&x$status%in%c("READY","EMPTY")&&!d%in%unlist(cache$manifest$stale_dates)},logical(1))
  rows<-unlist(lapply(cache$report_days[dates[good]],`[[`,"reports"),recursive=FALSE)
  rows<-Filter(function(r){t<-impact_synopsis_stamp(r$valid)
    isTRUE(t>=start&&t<end)&&r$state%in%c("AZ","NM")},rows)
  if(length(rows))rows<-rows[!duplicated(vapply(rows,`[[`,character(1),"id"))]
  list(complete=all(good),available_days=sum(good),expected_days=length(dates),rows=rows)
}
impact_synopsis_bulletin <- function(product) {
  if(!is.character(product)||!grepl("^[0-9]{12}-[A-Z0-9]{4}-[A-Z0-9]{6}-[A-Z0-9]+$",product))return(NULL)
  p<-strsplit(product,"-",fixed=TRUE)[[1L]];s<-p[1]
  date<-sprintf("%s-%s-%sT%s:%s:00Z",substr(s,1,4),substr(s,5,6),substr(s,7,8),substr(s,9,10),substr(s,11,12))
  query<-list(pil=p[4],center=p[2],ttaaii=p[3],sdate=date,
    edate=format(impact_synopsis_stamp(date)+60,"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),fmt="html",limit="1")
  paste0("https://mesonet.agron.iastate.edu/cgi-bin/afos/retrieve.py?",
    paste(paste0(names(query),"=",vapply(query,utils::URLencode,character(1),reserved=TRUE)),collapse="&"))
}

impact_synopsis_case <- function(cache,date,days=7L,label="Review example") {
  w<-impact_synopsis_window(date,days);start<-impact_synopsis_stamp(w$start);end<-impact_synopsis_stamp(w$end_exclusive)
  reports<-impact_synopsis_reports(cache,w);candidates<-list()
  add<-function(source,text,evidence,url=NULL,priority=10L) {
    candidates[[length(candidates)+1L]]<<-list(id=paste0(source,"-",length(candidates)+1L),source=source,
      text=text,evidence=evidence,url=url,priority=priority)
  }
  rr<-reports$rows
  if(reports$complete&&length(rr)) {
    impacts<-Filter(function(r)r$type%in%c("FLASH FLOOD","FLOOD","TSTM WND DMG","DEBRIS FLOW")&&
      is.character(r$remark)&&nzchar(trimws(r$remark)),rr)
    if(length(impacts)) {
      r<-impacts[[order(vapply(impacts,`[[`,character(1),"valid"))[1L]]]
      add("reports",sprintf("An NWS local storm report lists %s near %s, %s, with an event time of %s. The reporting source (%s) stated: %s",
        tolower(r$type),r$city,r$state,impact_synopsis_time_label(r$valid),r$source,paste0(substr(r$remark,1,260),if(nchar(r$remark)>260)" [excerpt; full report in evidence]"else"")),r,impact_synopsis_bulletin(r$product_id),1L)
    }
    groups<-list(rain=list(types=c("RAIN","HEAVY RAIN"),unit="INCH",label="rainfall",display="inches"),
      hail=list(types="HAIL",unit="INCH",label="hail diameter",display="inches"),
      wind=list(types=c("TSTM WND GST","NON-TSTM WND GST"),unit="MPH",label="wind gust",display="mph"))
    for(group in groups) {
      rs<-Filter(function(r)r$type%in%group$types&&toupper(r$unit)==group$unit&&
        is.finite(suppressWarnings(as.numeric(r$magnitude)))&&as.numeric(r$magnitude)>=0,rr)
      if(length(rs)) {
        r<-rs[[which.max(vapply(rs,function(r)as.numeric(r$magnitude),numeric(1)))]]
        add("reports",sprintf("The largest reported %s in this cached window was %s %s near %s, %s (%s; %s). %s",
          group$label,r$magnitude,group$display,r$city,r$state,paste("event time",impact_synopsis_time_label(r$valid)),r$qualifier,
          if(group$label=="rainfall")"Rainfall reporting durations can differ; this is not a seven-day total."else"These are reports, not regional records."),
          r,impact_synopsis_bulletin(r$product_id),5L)
      }
    }
  }
  # Segment overlap is half-open. Count each event once, never polygon updates.
  hazards<-lapply(cache$hazard$events,function(e) {
    e$segments<-Filter(function(s)isTRUE(impact_synopsis_stamp(s$start)<end&&impact_synopsis_stamp(s$end)>start)&&
      any(unlist(s$states)%in%c("AZ","NM")),e$segments)
    if(length(e$segments))e else NULL
  });hazards<-Filter(Negate(is.null),hazards)
  hazards<-hazards[!duplicated(vapply(hazards,`[[`,character(1),"id"))]
  hazard_complete<-isTRUE(start>=as.POSIXct(cache$hazard$start,tz="UTC")&&end<=as.POSIXct(cache$hazard$end_exclusive,tz="UTC"))
  # Gauge observations use calendar dates as labelled by USGS, not a noon conversion.
  flow_dates<-as.character(seq(as.Date(date)-days+1L,as.Date(date),by="day"))
  flow_rows<-list()
  for(i in seq_along(cache$flow$gauges)) {
    g<-cache$flow$gauges[[i]]
    for(r in cache$hydro[[i]]$rows)if(r$date%in%flow_dates) {
      usable<-isTRUE(r$history_supported)&&all(is.finite(c(impact_synopsis_num(r$cfs),impact_synopsis_num(r$p10),impact_synopsis_num(r$p90))))
      if(usable)flow_rows[[length(flow_rows)+1L]]<-list(id=g$id,name=g$name,state=g$state,url=g$usgs_url,
        management_note=g$management_note,date=r$date,cfs=r$cfs,p10=r$p10,p90=r$p90,
        sample_count=r$sample_count,approval=r$approval,qualifier=r$qualifier,
        high=r$cfs>r$p90,low=r$cfs<r$p10)
    }
  }
  endpoint<-Filter(function(r)r$date==as.character(date),flow_rows)
  high<-sum(vapply(endpoint,`[[`,logical(1),"high"));low<-sum(vapply(endpoint,`[[`,logical(1),"low"))
  if(length(endpoint)&&high+low>0L) {
    r<-Filter(function(r)r$high||r$low,endpoint)[[1L]]
    add("flow",sprintf("On %s, %s of %s historically supported gauges were above the calendar-day 90th percentile and %s were below the 10th. Daily-mean flow can reflect management and diversions; these are not flood-stage or damage counts.",
      impact_synopsis_date_label(date),high,length(endpoint),low),list(endpoint=as.character(date),eligible=length(endpoint),high=high,low=low,rows=endpoint),r$url,2L)
  }
  # Select cases covering the entire window. Do not infer ongoing status from missing out dates.
  fire_covered<-vapply(cache$fire$cases,function(c)isTRUE(start>=as.POSIXct(c$start,tz="UTC")&&end<=as.POSIXct(c$end_exclusive,tz="UTC")),logical(1))
  fires<-unlist(lapply(cache$fire_cases[fire_covered],`[[`,"incidents"),recursive=FALSE)
  if(length(fires)) {
    fires<-fires[order(vapply(fires,function(r)if(is.character(r$updated))r$updated else "",character(1)),decreasing=TRUE)]
    fires<-fires[!duplicated(vapply(fires,`[[`,character(1),"id"))]
  }
  new<-Filter(function(r)isTRUE(r$type=="WF"&&r$state%in%c("AZ","NM")&&
    impact_synopsis_stamp(r$discovered)>=start&&impact_synopsis_stamp(r$discovered)<end)&&
    (is.null(r$out)||isTRUE(impact_synopsis_stamp(r$out)>=impact_synopsis_stamp(r$discovered))),fires)
  if(any(fire_covered)&&length(new))add("wildfire",sprintf("The archive lists %s wildfire incident records with discovery times in this window; %s. Discovery dates are not necessarily first-report dates. Prescribed fires are excluded. Later record updates and latest reported acreage do not establish area burned or fire growth during the window.",length(new),impact_synopsis_discovery_dates(new)),
    list(count=length(new),incidents=new),new[[1L]]$source_url,3L)
  candidates<-candidates[order(vapply(candidates,`[[`,integer(1),"priority"))]
  selected<-head(candidates,3L)
  list(label=label,window=w,reports=list(complete=reports$complete,available_days=reports$available_days,
    expected_days=reports$expected_days,count=length(rr),types=as.list(table(vapply(rr,`[[`,character(1),"type"))),rows=rr),
    hazards=list(complete=hazard_complete,count=length(hazards),events=hazards),
    flow=list(endpoint=as.character(date),configured=length(cache$flow$gauges),eligible=length(endpoint),high=high,low=low,
      eligible_gauge_days=length(flow_rows),expected_gauge_days=length(cache$flow$gauges)*days),
    wildfire=list(complete=any(fire_covered),new=length(new),incidents=new,snapshot_built_utc=cache$fire$built_utc),
    candidates=candidates,selected=selected)
}

impact_synopsis_select <- function(cache,restrict_flow=TRUE) {
  dates<-as.Date(names(cache$report_days))
  if(restrict_flow)dates<-dates[dates>=as.Date(cache$flow$start)+6L&dates<=as.Date(cache$flow$cutoff)]
  # Restrict examples to dates actually offered in this cached Explorer month.
  dates<-dates[format(dates,"%Y-%m")==substr(cache$manifest$end_exclusive,1,7)|
    format(dates,"%Y-%m")==format(as.Date(cache$manifest$end_exclusive)-1,"%Y-%m")]
  scores<-lapply(as.character(dates),function(d){r<-impact_synopsis_reports(cache,impact_synopsis_window(d));
    data.frame(date=d,complete=r$complete,reports=length(r$rows))})
  scores<-do.call(rbind,scores);scores<-scores[scores$complete,,drop=FALSE]
  if(nrow(scores)<2L)stop("Not enough completely cached seven-day windows; select cached sources explicitly.")
  active<-scores$date[which.max(scores$reports)]
  quiet<-scores[abs(as.numeric(as.Date(scores$date)-as.Date(active)))>=7L,,drop=FALSE]
  if(!nrow(quiet))stop("No nonoverlapping lower-report example is cached.")
  quiet<-quiet$date[which.min(quiet$reports)]
  data.frame(label=c("Active report window","Lower-report comparison"),date=c(active,quiet),days=7L)
}

impact_synopsis_support_table <- function(b) {
  esc<-impact_synopsis_escape
  text<-function(x)if(is.null(x)||!length(x))"Unavailable"else as.character(x)
  if(b$source=="reports") {
    r<-b$evidence
    data<-list(c("Event time (UTC)",r$valid),c("Report",r$type),c("Location",paste(r$city,r$state)),
      c("Reported magnitude",paste(r$magnitude,r$unit,r$qualifier)),c("Reporting source",r$source),c("Full report text",r$remark))
    return(paste0('<table>',paste(vapply(data,function(x)paste0('<tr><th>',esc(x[1]),'</th><td>',esc(x[2]),'</td></tr>'),character(1)),collapse=""),'</table>'))
  }
  if(b$source=="flow") {
    headers<-c("Gauge / context","USGS date","Daily mean (cfs)","10th / 90th (cfs)","Reference samples","Status")
    rows<-lapply(b$evidence$rows,function(r)c(paste(r$name,text(r$management_note),sep=" \u2014 "),r$date,r$cfs,
      paste(r$p10,r$p90,sep=" / "),text(r$sample_count),paste(text(r$approval),text(r$qualifier))))
    caption<-"Available approved calendar-day reference values; exact reference-year bounds are not supplied by this Statistics API cache."
  } else {
    headers<-c("Incident / state","Discovery (UTC)","Record updated (UTC)","Latest reported acres")
    rows<-lapply(b$evidence$incidents,function(r)c(paste(r$name,r$state),r$discovered,text(r$updated),text(r$acres)))
    caption<-"Wildfire records only. Discovery time is not first bulletin time; acreage may reflect later updates. No period burned-area total is calculated."
  }
  paste0('<p>',esc(caption),'</p><div style="overflow-x:auto"><table><thead><tr>',
    paste0('<th>',esc(headers),'</th>',collapse=""),'</tr></thead><tbody>',
    paste(vapply(rows,function(row)paste0('<tr>',paste0('<td>',esc(row),'</td>',collapse=""),'</tr>'),character(1)),collapse=""),'</tbody></table></div>')
}

impact_synopsis_html <- function(result) {
  esc<-impact_synopsis_escape
  cards<-vapply(result$cases,function(c) {
    w<-c$window
    bullets<-if(length(c$selected))paste(vapply(c$selected,function(b)paste0('<li>',esc(b$text),
      ' <a href="#',esc(paste0(w$date,"-",b$id)),'">Evidence</a></li>'),character(1)),collapse="") else
      '<li>No supported highlight was selected. Missing data are not evidence of quiet conditions.</li>'
    details<-paste(vapply(c$candidates,function(b)paste0('<details id="',esc(paste0(w$date,"-",b$id)),'"><summary>',esc(b$source),' evidence</summary><p>',
      esc(b$text),'</p>',if(is.character(b$url))paste0('<p><a target="_blank" rel="noopener" href="',esc(b$url),'">Open source record</a></p>')else"",
      impact_synopsis_support_table(b),'</details>'),character(1)),collapse="")
    year<-as.integer(substr(w$date,1,4))+(as.integer(substr(w$date,6,7))>=10L)
    explorer<-if(year%in%c(2025L,2026L))paste0("https://cales.arizona.edu/climate/watch/daily-explorer/archive/wy",year,"/")else
      "https://cales.arizona.edu/climate/watch/pages/daily-explorer.html"
    paste0('<section><h2>',esc(c$label),'</h2><p>',esc(impact_synopsis_window_label(w)),'</p><ul>',bullets,'</ul>',
      '<h3>Coverage and context</h3><table><tr><th>Source</th><th>Cached support</th></tr>',
      '<tr><td>Local storm reports</td><td>',c$reports$count,' reports; ',c$reports$available_days,'/',c$reports$expected_days,
      ' UTC-day files complete. ',if(c$reports$complete)'Complete window.'else'Partial / unavailable; report highlights withheld.','</td></tr>',
      '<tr><td>NWS hazards</td><td>',c$hazards$count,' unique events active during window; ',if(c$hazards$complete)'complete archived interval.'else'partial / unavailable interval.',
      ' Issued hazards are context, not observed impacts.</td></tr>',
      '<tr><td>Streamflow</td><td>',c$flow$eligible,'/',c$flow$configured,' gauges support endpoint historical comparisons; ',
      c$flow$eligible_gauge_days,'/',c$flow$expected_gauge_days,' possible gauge-days support comparisons. USGS calendar dates; provisional values can change. NOAA stage thresholds are not reconstructed for these past dates.</td></tr>',
      '<tr><td>Wildfire</td><td>',if(c$wildfire$complete)paste(c$wildfire$new,'newly discovered wildfires in archived records.')else'Window unavailable; no quiet-condition inference.',
      ' Record snapshot: ',esc(c$wildfire$snapshot_built_utc),'.</td></tr></table>',
      '<p><a href="',esc(explorer),'" target="_blank" rel="noopener">Related Explorer</a> \u2014 select the matching available date; this link does not preset controls.</p>',
      '<details><summary>All candidate evidence (including unselected candidates)</summary>',details,'</details></section>')
  },character(1))
  paste0('<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">',
    '<title>Synopsis impact evidence \u2014 local review</title><style>body{font:16px/1.55 system-ui;color:#243b45;background:#f0f5f6;max-width:1050px;margin:24px auto;padding:0 16px}section{background:white;border:1px solid #cbdde3;border-radius:10px;padding:22px;margin:20px 0}table{border-collapse:collapse;width:100%}th,td{text-align:left;vertical-align:top;padding:10px;border-bottom:1px solid #d4e1e6}a{color:#12647a}li{margin:12px 0}details{margin:12px 0}pre{white-space:pre-wrap;overflow-wrap:anywhere;font-size:13px;max-height:420px;overflow:auto}h1{font-size:28px}</style>',
    '<h1>Synopsis: extremes and impact evidence</h1><p>Local cached-data review \u2014 no downloads or publication. These examples are chosen by report activity, not an overall weather-severity ranking. Lower-report does not mean all sources were quiet.</p>',
    '<p>At most three highlights per example. Reports and NWS hazards use precipitation-aligned noon UTC endpoints; streamflow retains USGS calendar dates. Historical archives can include later revisions. No causal connection is inferred between sources.</p>',
    paste(cards,collapse=""),'<p><a href="evidence.json">Full evidence JSON</a> \u00b7 <a href="build-summary.csv">Build measurements</a></p>',
    '<script>function revealEvidence(){const id=location.hash.slice(1);const target=document.getElementById(id);if(!target)return;for(let e=target;e;e=e.parentElement){if(e.tagName==="DETAILS")e.open=true;}target.scrollIntoView({block:"start"});}window.addEventListener("hashchange",revealEvidence);revealEvidence();</script></html>')
}

build_synopsis_impacts_pilot <- function(sources=impact_synopsis_sources(),cases=NULL,
    output_dir="data/diagnostics/synopsis-impacts-pilot") {
  started<-proc.time()[["elapsed"]];out<-impact_synopsis_output(output_dir)
  cache<-impact_synopsis_load(sources)
  caches<-list(main=cache);case_sources<-list(main=sources)
  if(!is.null(cases)&&"source"%in%names(cases)&&any(cases$source=="quiet")&&is.character(sources$quiet_explorer)) {
    qs<-sources;qs$explorer<-sources$quiet_explorer;qs$quiet_explorer<-NULL
    caches$quiet<-impact_synopsis_load(qs);case_sources$quiet<-qs
  }
  if(is.null(cases)) {
    active<-impact_synopsis_select(cache)[1L,,drop=FALSE];active$source<-"main"
    if(is.character(sources$quiet_explorer)) {
      qs<-sources;qs$explorer<-sources$quiet_explorer;qs$quiet_explorer<-NULL
      caches$quiet<-impact_synopsis_load(qs);case_sources$quiet<-qs
      quiet<-impact_synopsis_select(caches$quiet,restrict_flow=FALSE)[2L,,drop=FALSE]
      quiet$label<-"Quiet storm-report comparison";quiet$source<-"quiet"
    } else {quiet<-impact_synopsis_select(cache)[2L,,drop=FALSE];quiet$source<-"main"}
    cases<-rbind(active,quiet)
  }
  if(!is.data.frame(cases)||!all(c("label","date","days")%in%names(cases))||nrow(cases)>12L||!nrow(cases))stop("Choose one to twelve labelled review cases.")
  if(!"source"%in%names(cases))cases$source<-"main"
  if(any(!cases$source%in%names(caches)))stop("Unknown cached case source.")
  used<-unique(unlist(lapply(caches,`[[`,"files"),use.names=FALSE))
  if(any(startsWith(used,paste0(out,"/"))))stop("Output cannot contain input files.")
  result<-list(pilot="synopsis-impacts-local",schema_version=1L,requests=0L,
    built_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),sources=case_sources,plan=cases,
    cases=lapply(seq_len(nrow(cases)),function(i){
      c<-impact_synopsis_case(caches[[cases$source[i]]],cases$date[i],cases$days[i],cases$label[i]);c$source<-cases$source[i];c}))
  jsonlite::write_json(result,file.path(out,"evidence.json"),auto_unbox=TRUE,pretty=TRUE,null="null",na="null")
  writeLines(impact_synopsis_html(result),file.path(out,"index.html"),useBytes=TRUE)
  case_summary<-do.call(rbind,lapply(result$cases,function(c)data.frame(label=c$label,date=c$window$date,
    days=c$window$days,reports=c$reports$count,reports_complete=c$reports$complete,hazards=c$hazards$count,
    hazards_complete=c$hazards$complete,flow_eligible=c$flow$eligible,flow_configured=c$flow$configured,
    high_flow=c$flow$high,low_flow=c$flow$low,new_wildfires=c$wildfire$new,
    wildfire_complete=c$wildfire$complete,selected_highlights=length(c$selected))))
  utils::write.csv(case_summary,file.path(out,"case-summary.csv"),row.names=FALSE)
  inputs<-data.frame(path=used,sha256=vapply(used,function(f)digest::digest(file=f,algo="sha256",serialize=FALSE),character(1)))
  utils::write.csv(inputs,file.path(out,"input-checksums.csv"),row.names=FALSE)
  files<-c("evidence.json","index.html","input-checksums.csv","case-summary.csv")
  hashes<-data.frame(path=files,sha256=vapply(file.path(out,files),function(f)digest::digest(file=f,algo="sha256",serialize=FALSE),character(1)))
  utils::write.csv(hashes,file.path(out,"release-checksums.csv"),row.names=FALSE)
  summary<-data.frame(status="READY",cases=nrow(cases),requests=0L,input_files=nrow(inputs),
    input_bytes=sum(file.info(used)$size),output_bytes=sum(file.info(file.path(out,files))$size),seconds=proc.time()[["elapsed"]]-started)
  utils::write.csv(summary,file.path(out,"build-summary.csv"),row.names=FALSE)
  print(summary,row.names=FALSE);invisible(list(directory=out,summary=summary,cases=cases))
}

validate_synopsis_impacts_pilot <- function(directory="data/diagnostics/synopsis-impacts-pilot") {
  for(spec in c("release-checksums.csv","input-checksums.csv")) {
    hashes<-utils::read.csv(file.path(directory,spec),stringsAsFactors=FALSE)
    for(i in seq_len(nrow(hashes))) {
      path<-if(spec=="release-checksums.csv")file.path(directory,hashes$path[i])else hashes$path[i]
      if(!file.exists(path)||digest::digest(file=path,algo="sha256",serialize=FALSE)!=hashes$sha256[i])stop("Missing or changed evidence input/output: ",path)
    }
  }
  result<-impact_synopsis_read(file.path(directory,"evidence.json"))
  stopifnot(identical(result$pilot,"synopsis-impacts-local"),result$requests==0L)
  caches<-lapply(result$sources,impact_synopsis_load)
  for(c in result$cases) {
    replay<-impact_synopsis_case(caches[[c$source]],c$window$date,c$window$days,c$label);replay$source<-c$source
    canonical<-function(x)jsonlite::toJSON(x,auto_unbox=TRUE,null="null",na="null")
    stopifnot(identical(as.character(canonical(replay)),as.character(canonical(c))),length(c$selected)<=3L)
  }
  stopifnot(identical(charToRaw(paste(readLines(file.path(directory,"index.html"),warn=FALSE,encoding="UTF-8"),collapse="\n")),charToRaw(impact_synopsis_html(result))))
  status<-data.frame(status="PASS",cases=length(result$cases),requests=0L,inputs_verified=length(unique(unlist(lapply(caches,`[[`,"files"),use.names=FALSE))))
  print(status,row.names=FALSE);invisible(status)
}
