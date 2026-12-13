# Cached local review only; never sourced by the daily publisher.
.home_source<-Filter(function(x)is.character(x)&&length(x)==1L&&grepl("home-impact-maps-pilot[.]R$",x),lapply(sys.frames(),function(f)f$ofile))
source(file.path(dirname(tail(.home_source,1)[[1L]]),"conditions-synopsis-impacts-pilot.R"),local=TRUE)
rm(.home_source)

home_impacts_case <- function(cache,date,label,partial=FALSE) {
  w<-impact_synopsis_window(date,7L)
  if(partial)cache$report_days[[substr(w$start,1,10)]]<-NULL
  x<-impact_synopsis_case(cache,date,7L,label)
  x$reports$rows<-lapply(x$reports$rows,function(r){r$source_record<-impact_synopsis_bulletin(r$product_id);r})
  mapped<-function(r)is.numeric(r$lat)&&length(r$lat)==1L&&is.finite(r$lat)&&abs(r$lat)<=90&&
    is.numeric(r$lon)&&length(r$lon)==1L&&is.finite(r$lon)&&abs(r$lon)<=180
  list(label=label,window=w,partial_demo=partial,
    reports=list(complete=x$reports$complete,count=x$reports$count,available_days=x$reports$available_days,
      expected_days=x$reports$expected_days,unmapped=sum(!vapply(x$reports$rows,mapped,logical(1))),rows=unname(x$reports$rows)),
    fires=list(complete=x$wildfire$complete,count=x$wildfire$new,
      unmapped=sum(!vapply(x$wildfire$incidents,mapped,logical(1))),rows=unname(x$wildfire$incidents)))
}
home_impacts_payload <- function(sources=impact_synopsis_sources()) {
  main<-impact_synopsis_load(sources)
  qs<-sources;qs$explorer<-sources$quiet_explorer;qs$quiet_explorer<-NULL
  quiet<-impact_synopsis_load(qs)
  active<-impact_synopsis_select(main)[1L,,drop=FALSE]
  low<-impact_synopsis_select(quiet,restrict_flow=FALSE)[2L,,drop=FALSE]
  list(schema=1L,requests=0L,cases=list(
    home_impacts_case(main,active$date,"Active storm-report window"),
    home_impacts_case(quiet,low$date,"Lower-report comparison"),
    home_impacts_case(main,active$date,"Partial-coverage demonstration",TRUE)),
    files=unique(c(main$files,quiet$files)))
}
home_impacts_html <- function(payload) {
  json<-as.character(jsonlite::toJSON(payload,auto_unbox=TRUE,null="null",na="null",digits=NA))
  json<-gsub("<","\\u003c",json,fixed=TRUE)
  paste0('<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Recent impacts - local Home review</title>',
    '<link rel="stylesheet" href="leaflet.css"><link rel="stylesheet" href="pilot.css"></head><body><main>',
    '<p>Southwest Climate Watch &middot; Local Home-page concept</p><h1>Recent reported impacts</h1>',
    '<p>Historical cached examples for layout review, not current conditions. No publication or source refresh.</p>',
    '<label>Review window <select id="case"></select></label> <label>Map layout <select id="layout"><option value="separate">Two small maps</option><option value="combined">Combined map with layers</option></select></label>',
    '<p id="window"></p><p id="coverage" role="status"></p><p id="note"></p>',
    '<div id="separate"><section><h2>Storm reports <span id="report-count"></span></h2><label>Report type <select id="type"></select></label><p id="types"></p><div id="reports-map" class="map"></div></section>',
    '<section><h2>Wildfire discoveries <span id="fire-count"></span></h2><p>Point size: latest reported acres. Not area burned during this window.</p><p>Small &lt;10 &middot; medium 10&ndash;99 &middot; large 100&ndash;999 &middot; largest &ge;1,000; dashed = size unavailable.</p><div id="fires-map" class="map"></div></section></div>',
    '<section id="combined" hidden><h2>Reports and wildfire discoveries</h2><div id="combined-map" class="map"></div></section>',
    '<p>Report colors distinguish rain/flood (blue), wind/dust (brown), hail (green), snow/ice (purple), tornado (red), and other reports (gray). Fires are orange. Counts are records, not unique storms or severity rankings.</p>',
    '<section><h2>Selected record</h2><div id="selected">Click a map point or a table button.</div></section>',
    '<details><summary>Storm-report table</summary><div class="scroll"><table><thead><tr><th>Type</th><th>Event time (UTC)</th><th>Location</th><th>Source</th></tr></thead><tbody id="reports-table"></tbody></table></div></details>',
    '<details><summary>Wildfire discovery table</summary><div class="scroll"><table><thead><tr><th>Incident</th><th>Discovery (UTC)</th><th>Latest acres</th><th>Recorded out time (UTC)</th></tr></thead><tbody id="fires-table"></tbody></table></div></details>',
    '<p>Discovery time is not necessarily first-report time. Only AZ/NM wildfire discoveries within the window are shown; prescribed fires and carry-in fires are excluded. Missing out dates do not establish ongoing burning. Later revisions and acreage can postdate the period. Rainfall durations can differ.</p>',
    '<p><a id="explorer" target="_blank" rel="noopener">Open related Daily Explorer</a> &mdash; choose the displayed date and seven-day window there; this link does not preset controls.</p>',
    '<p>Browser basemap tiles require internet; record data and Leaflet are local. Build/validation make zero requests. <a href="build-summary.csv">Workload</a> &middot; <a href="case-summary.csv">Coverage</a></p>',
    '<script type="application/json" id="payload">',json,'</script><script src="leaflet.js"></script><script src="pilot.js"></script></main></body></html>')
}
build_home_impact_maps_pilot <- function(sources=impact_synopsis_sources(),output_dir="data/diagnostics/home-impact-maps-pilot") {
  started<-proc.time()[["elapsed"]];out<-impact_synopsis_output(output_dir)
  payload<-home_impacts_payload(sources);used<-payload$files;payload$files<-NULL
  if(any(startsWith(normalizePath(used,winslash="/"),paste0(out,"/"))))stop("Output overlaps cached inputs.")
  inputs<-unique(c(used,"R/home-impact-maps-pilot.R","R/conditions-synopsis-impacts-pilot.R",
    "site/stations/leaflet.js","site/stations/leaflet.css","site/stations/leaflet-package-LICENSE",
    "scripts/home-impact-maps-pilot.js","scripts/home-impact-maps-pilot.css"))
  inputs<-normalizePath(inputs,winslash="/",mustWork=TRUE)
  hashes<-function(paths)data.frame(path=paths,sha256=vapply(paths,function(p)digest::digest(file=p,algo="sha256",serialize=FALSE),character(1)),row.names=NULL)
  jsonlite::write_json(list(sources=sources,payload=payload),file.path(out,"release.json"),auto_unbox=TRUE,null="null",na="null",digits=NA)
  writeLines(enc2utf8(home_impacts_html(payload)),file.path(out,"index.html"),useBytes=TRUE)
  for(f in c("leaflet.js","leaflet.css","leaflet-package-LICENSE"))stopifnot(file.copy(file.path("site/stations",f),file.path(out,f),overwrite=TRUE))
  for(ext in c("js","css"))stopifnot(file.copy(paste0("scripts/home-impact-maps-pilot.",ext),file.path(out,paste0("pilot.",ext)),overwrite=TRUE))
  cases<-do.call(rbind,lapply(payload$cases,function(c)data.frame(label=c$label,date=c$window$date,
    reports=c$reports$count,reports_complete=c$reports$complete,reports_unmapped=c$reports$unmapped,
    wildfire_discoveries=c$fires$count,wildfire_complete=c$fires$complete,fires_unmapped=c$fires$unmapped)))
  utils::write.csv(cases,file.path(out,"case-summary.csv"),row.names=FALSE)
  utils::write.csv(hashes(inputs),file.path(out,"input-checksums.csv"),row.names=FALSE)
  assets<-c("release.json","index.html","leaflet.js","leaflet.css","leaflet-package-LICENSE","pilot.js","pilot.css","case-summary.csv","input-checksums.csv")
  bytes<-sum(file.info(file.path(out,assets))$size)
  report<-data.frame(status="READY",cases=length(payload$cases),requests=0L,input_files=length(inputs),
    input_bytes=sum(file.info(inputs)$size),output_bytes=bytes,seconds=proc.time()[["elapsed"]]-started)
  utils::write.csv(report,file.path(out,"build-summary.csv"),row.names=FALSE)
  assets<-c(assets,"build-summary.csv");h<-hashes(file.path(out,assets));h$path<-assets
  utils::write.csv(h,file.path(out,"release-checksums.csv"),row.names=FALSE)
  print(report,row.names=FALSE);invisible(list(directory=out,summary=report))
}
validate_home_impact_maps_pilot <- function(directory="data/diagnostics/home-impact-maps-pilot") {
  for(spec in c("input-checksums.csv","release-checksums.csv")) {
    h<-utils::read.csv(file.path(directory,spec),stringsAsFactors=FALSE)
    for(i in seq_len(nrow(h))) {
      p<-if(spec=="input-checksums.csv")h$path[i]else file.path(directory,h$path[i])
      if(!file.exists(p)||digest::digest(file=p,algo="sha256",serialize=FALSE)!=h$sha256[i])stop("Missing or changed pilot input/output: ",p)
    }
  }
  saved<-impact_synopsis_read(file.path(directory,"release.json"))
  replay<-home_impacts_payload(saved$sources);replay$files<-NULL
  canon<-function(x)as.character(jsonlite::toJSON(x,auto_unbox=TRUE,null="null",na="null",digits=NA))
  stopifnot(identical(canon(replay),canon(saved$payload)),saved$payload$requests==0L)
  actual<-paste(readLines(file.path(directory,"index.html"),encoding="UTF-8",warn=FALSE),collapse="\n")
  stopifnot(identical(charToRaw(enc2utf8(actual)),charToRaw(enc2utf8(home_impacts_html(replay)))))
  result<-data.frame(status="PASS",cases=length(replay$cases),requests=0L,counts_and_windows_replayed=TRUE)
  print(result,row.names=FALSE);invisible(result)
}
