# Isolated wildfire staging review. No operational site or daily settings changes.
source("R/wildfire-explorer.R")
source("R/streamflow-staging.R")
wildfire_trial_root <- function() "data/diagnostics/wildfire-staging/viewer"
wildfire_safe_path <- function(x) is.character(x)&&length(x)==1L&&grepl("^[A-Za-z0-9_./-]+$",x)&&!startsWith(x,"/")&&!any(strsplit(x,"/",fixed=TRUE)[[1]]%in%c(".","..",""))
wildfire_copy <- function(from,to){dir.create(dirname(to),recursive=TRUE,showWarnings=FALSE);if(!file.copy(from,to,overwrite=TRUE))stop("Cannot copy ",from)}
wildfire_read <- function(f) rawToChar(readBin(f,"raw",n=file.info(f)$size))
wildfire_hash <- function(f) digest::digest(file=f,algo="sha256",serialize=FALSE)
export_wildfire_seed <- function(output="data/diagnostics/wildfire-transfer/swc-wildfire-seed.tar.gz"){
 source("scripts/load-daily-explorer-connected.R",local=FALSE)
 validate_wildfire_explorer()
 roots<-c("data/raw/wildfire-pilot","data/diagnostics/daily-explorer-wildfire/inputs/viewer")
 files<-unlist(lapply(roots,list.files,recursive=TRUE,full.names=TRUE),use.names=FALSE)
 if(!length(files)||any(!vapply(files,wildfire_safe_path,logical(1))))stop("Unsafe or empty wildfire seed.")
 links<-Sys.readlink(files);if(any(!is.na(links)&nzchar(links)))stop("Seed must contain regular files only.")
 work<-tempfile("wildfire-seed-");dir.create(work);on.exit(unlink(work,recursive=TRUE),add=TRUE)
 for(f in files)wildfire_copy(f,file.path(work,f))
 manifest<-list(schema_version=1L,public_wildfire_seed=TRUE,files=lapply(files,function(f)list(path=f,sha256=wildfire_hash(f))))
 jsonlite::write_json(manifest,file.path(work,"wildfire-seed.json"),auto_unbox=TRUE,pretty=TRUE)
 dir.create(dirname(output),recursive=TRUE,showWarnings=FALSE);absolute<-normalizePath(dirname(output),winslash="/",mustWork=TRUE)
 archive<-file.path(absolute,basename(output));old<-setwd(work);on.exit(setwd(old),add=TRUE)
 utils::tar(archive,c("wildfire-seed.json",files),compression="gzip",tar="internal");setwd(old)
 writeLines(paste(wildfire_hash(archive),basename(output)),paste0(output,".sha256"))
 print(data.frame(bundle=output,files=length(files),bytes=file.info(output)$size));invisible(output)
}
import_wildfire_seed <- function(bundle){
 if(!file.exists(bundle)||!file.exists(paste0(bundle,".sha256")))stop("Seed and SHA256 sidecar required.")
 expected<-strsplit(readLines(paste0(bundle,".sha256"),n=1L),"[[:space:]]+")[[1]][1]
 if(!grepl("^[a-f0-9]{64}$",expected)||wildfire_hash(bundle)!=expected)stop("Transfer checksum mismatch.")
 paths<-utils::untar(bundle,list=TRUE,tar="internal")
 allowed<-function(p)p=="wildfire-seed.json"||startsWith(p,"data/raw/wildfire-pilot/")||startsWith(p,"data/diagnostics/daily-explorer-wildfire/inputs/viewer/")
 if(!length(paths)||any(!vapply(paths,wildfire_safe_path,logical(1)))||any(!vapply(paths,allowed,logical(1)))||anyDuplicated(paths))stop("Unsafe seed entries.")
 tar<-if(.Platform$OS.type=="windows")file.path(Sys.getenv("SystemRoot","C:/Windows"),"System32/tar.exe")else Sys.which("tar")
 if(!nzchar(tar)||!file.exists(tar))stop("tar is required to inspect archive entry types.")
 types<-system2(tar,c("-tvzf",shQuote(normalizePath(bundle,winslash="/"))),stdout=TRUE,stderr=TRUE)
 if(!is.null(attr(types,"status"))||length(types)!=length(paths)||any(!startsWith(types,"-")))stop("Seed must contain regular files only; no links or directories.")
 work<-tempfile("wildfire-import-");dir.create(work);on.exit(unlink(work,recursive=TRUE),add=TRUE)
 utils::untar(bundle,exdir=work,tar="internal")
 manifest<-jsonlite::read_json(file.path(work,"wildfire-seed.json"));stopifnot(isTRUE(manifest$public_wildfire_seed),manifest$schema_version==1L)
 listed<-vapply(manifest$files,`[[`,character(1),"path")
 if(!setequal(paths,c("wildfire-seed.json",listed))||anyDuplicated(listed))stop("Seed manifest entries differ.")
 for(f in manifest$files)if(!identical(wildfire_hash(file.path(work,f$path)),f$sha256))stop("Seed file checksum mismatch: ",f$path)
 copied<-preserved<-0L
 for(f in manifest$files){if(file.exists(f$path)){if(wildfire_hash(f$path)!=f$sha256)preserved<-preserved+1L}else{wildfire_copy(file.path(work,f$path),f$path);copied<-copied+1L}}
 print(data.frame(status="PASS",files=length(listed),copied=copied,differing_existing_preserved=preserved));invisible(manifest)
}
wildfire_timeline_assets <- function()c(
 "scripts/storm-reports-assets/report-view-stats.js", "scripts/storm-reports-assets/storm-reports.js", "scripts/storm-reports-assets/storm-reports.css",
 "scripts/nws-hazards-assets/hazard-model.js", "scripts/nws-hazards-assets/hazards-explorer.js", "scripts/nws-hazards-assets/hazards-explorer.css")
wildfire_timeline_html <- function(html,trial){
 # Older accepted connected pages may predate the reviewed two-event-row UI.
 # Replace UI only; datasets, maps and accepted release seals stay read-only.
 for(name in c("report-view-stats","storm-reports","hazard-model","hazards-explorer")){
  html<-gsub(paste0('<script[^>]*src="[^"]*',name,'([.]swc-[a-f0-9]{16})?[.]js"[^>]*></script>'),"",html,perl=TRUE)
  html<-gsub(paste0('<link[^>]*href="[^"]*',name,'([.]swc-[a-f0-9]{16})?[.]css"[^>]*>'),"",html,perl=TRUE)
 }
 if(!grepl('id="show-report-row"',html,fixed=TRUE)){
  controls<-'<div class="event-row-controls"><label><input type="checkbox" id="show-report-row" checked> Storm reports</label><label><input type="checkbox" id="show-hazard-row" checked> NWS hazards</label><span class="muted small">Daily counts below the weather bars</span></div>'
  html<-sub('<p id="storm-timeline-note"',paste0(controls,'<p id="storm-timeline-note"'),html,fixed=TRUE)
 }
 # Rebuild the compact, collapsed legend rather than leaving an old long legend above the chart.
 html<-gsub('<details class="event-legend">[\\s\\S]*?</details>',"",html,perl=TRUE)
 html<-gsub('<div id="(storm|hazard)-timeline-legend"[^>]*></div>',"",html,perl=TRUE)
 legend<-'<details class="event-legend"><summary>Event colors and counting</summary><p>Rows count observed reports, unique active NWS hazards, new wildfires and gauges above the historical 90th percentile. Fire categories overlap; ? means unavailable and + means partial coverage.</p><div id="storm-timeline-legend" class="storm-legend"></div><div id="hazard-timeline-legend"></div></details>'
 html<-sub('<p id="storm-timeline-note"',paste0(legend,'<p id="storm-timeline-note"'),html,fixed=TRUE)
 if(!grepl('class="event-timeline-layout"',html,fixed=TRUE)){
  html<-sub('<div id="timeline"[^>]*></div>','<div class="event-timeline-layout"><div class="event-row-labels" aria-hidden="true"><span>Reports</span><span>Hazards</span></div><div id="timeline" class="timeline" role="group" aria-label="Daily weather, report and hazard counts; select a date"></div></div>',html,perl=TRUE)
 }
 if(!grepl('id="hazard-timeline-detail"',html,fixed=TRUE))html<-sub('<p id="storm-timeline-detail"','<p id="hazard-timeline-detail" class="muted small" aria-live="polite"></p><p id="storm-timeline-detail"',html,fixed=TRUE)
 if(!grepl('id="hazard-panel"',html,fixed=TRUE)){
  panel<-'<details class="card" id="hazard-panel"><summary>NWS watches, warnings and advisories</summary><p class="muted small">Archived hazards active during the selected window. Dates, region and report timing follow the Explorer controls. Issued hazards are not observed impacts.</p><iframe id="hazard-frame" src="hazards/index.html?embedded=1" title="Archived NWS hazard map and linked table" style="width:100%;height:1200px;border:0" loading="lazy"></iframe></details>'
  html<-sub('<details id="circulation-panel"',paste0(panel,'<details id="circulation-panel"'),html,fixed=TRUE)
 }
 assets<-paste(vapply(wildfire_timeline_assets(),function(f){url<-paste0(trial,'timeline-ui/',basename(f));if(endsWith(f,'.css'))paste0('<link rel="stylesheet" href="',url,'">')else paste0('<script src="',url,'" defer></script>')},character(1)),collapse="")
 html<-sub('</head>',paste0(assets,'</head>'),html,fixed=TRUE)
 for(hook in c('id="show-report-row"','id="show-hazard-row"','class="event-row-labels"','id="hazard-frame"','id="hazard-timeline-detail"','id="hazard-timeline-legend"'))if(!grepl(hook,html,fixed=TRUE))stop("Missing reviewed timeline hook: ",hook)
 html
}
wildfire_stage_pages <- function(original,output,base="/climate/watch-staging/daily-explorer/",entry="wildfire-trial"){
 trial<-paste0(base,entry,"/");catalog<-jsonlite::read_json(file.path(original,"connected-catalog.json"))
 pages<-unique(c("index.html","current/index.html",vapply(catalog$months,`[[`,character(1),"viewer")))
 for(f in pages){
  html<-wildfire_read(file.path(original,f));target<-file.path(output,f)
  if(f!="index.html"){
   if(!grepl('id="streamflow-panel"',html,fixed=TRUE)||grepl('id="wildfire-panel"',html,fixed=TRUE))stop("Expected accepted Streamflow and no wildfire section: ",f)
   if(f=="current/index.html")assetbase<-base else{
    month<-sub("^months/([0-9]{4}-[0-9]{2})/.*$","\\1",f)
    row<-Filter(function(m)identical(m$month,month),catalog$months)
    if(length(row)!=1L)stop("Archive route ambiguous: ",f)
    assetbase<-paste0(base,"archive/wy",row[[1]]$water_year,"/months/",month,"/")
   }
   html<-sub('<base href="[^"]*">',paste0('<base href="',assetbase,'">'),html)
   script<-regmatches(html,regexpr('src="[^"]*/?explorer([.]swc-[a-f0-9]{16})?[.]js"',html,perl=TRUE))
   if(length(script)!=1L||!nzchar(script))stop("Explorer script hook missing: ",f)
   src<-sub('^src="|"$','',script);src<-sub('"$','',src)
   basename_js<-basename(src);relative<-file.path(dirname(f),basename_js)
   if(!file.exists(file.path(original,relative)))stop("Missing accepted centered-grid client: ",relative)
   centered<-wildfire_centered_client(wildfire_read(file.path(original,relative)))
   centered_path<-file.path(dirname(f),"wildfire-centered.js");dir.create(dirname(file.path(output,centered_path)),recursive=TRUE,showWarnings=FALSE)
   writeBin(charToRaw(centered),file.path(output,centered_path))
   html<-sub(script,paste0('src="',trial,centered_path,'"'),html,fixed=TRUE)
   html<-wildfire_timeline_html(html,trial)
   panel<-wildfire_read(file.path(output,"wildfire-panel.html"))
   html<-sub('<details id="storm-panel"',paste0(panel,'\n<details id="storm-panel"'),html,fixed=TRUE)
  }
  head<-paste0('<link rel="stylesheet" href="',trial,'explorer-context.css"><script src="',trial,'wildfire/wildfire-model.js"></script><script src="',trial,'explorer-context.js" defer></script>')
  html<-sub('</head>',paste0(head,'</head>'),html,fixed=TRUE)
  writeBin(charToRaw(html),target)
 }
 invisible(pages)
}
build_wildfire_trial <- function(source_dir="site/_site/daily-explorer",download=TRUE){
 streamflow_staging_guard();source("scripts/load-daily-explorer-connected.R",local=FALSE);source("R/daily-explorer-connected-staging.R",local=FALSE)
 validate_connected_static(source_dir)
 original<-file.path(source_dir,"connected");seal<-file.path(original,"connected-release.json");accepted<-jsonlite::read_json(seal)
 catalog<-jsonlite::read_json(file.path(original,"connected-catalog.json"))
 years<-sort(unique(vapply(Filter(function(m)m$kind=="archive",catalog$months),function(m)as.integer(m$water_year),integer(1))))
 if(!identical(years,c(2025L,2026L)))stop("Both accepted archive years required.")
 for(m in catalog$months){
  data_root<-if(m$kind=="current")source_dir else file.path(source_dir,"archive",paste0("wy",m$water_year),"months",m$month)
  for(f in c("hazard-timeline.json","hazards/index.html"))if(!file.exists(file.path(data_root,f)))stop("Required accepted hazard data missing: ",file.path(data_root,f))
 }
 dates<-sort(unique(unlist(lapply(catalog$months,`[[`,"dates"),use.names=FALSE)))
 cases<-wildfire_explorer_cases(dates)
 input<-"data/diagnostics/wildfire-staging/inputs"
 prior<-"data/diagnostics/daily-explorer-wildfire/inputs/viewer"
 c<-tryCatch(jsonlite::read_json(file.path(prior,"wildfire-data.json"))$cases,error=function(e)NULL)
 reuse<-!is.null(c)&&identical(vapply(c,`[[`,character(1),"id"),cases$id)&&identical(vapply(c,`[[`,character(1),"start"),cases$start)&&identical(vapply(c,`[[`,character(1),"end_exclusive"),cases$end_exclusive)
 if(reuse){validate_wildfire_pilot(prior);directory<-prior;requests<-0L}else{
  x<-build_wildfire_pilot(download=download,cases=cases,root=input);directory<-x$directory;requests<-x$summary$requests
 }
 output<-wildfire_trial_root();if(dir.exists(output))stop("Existing trial build directory; preserve it by renaming data/diagnostics/wildfire-staging/viewer before rebuilding.")
 dir.create(output,recursive=TRUE)
 for(f in accepted$files){if(!wildfire_safe_path(f$path))stop("Unsafe accepted file.");wildfire_copy(file.path(original,f$path),file.path(output,f$path))}
 widget<-file.path(output,"wildfire");for(f in list.files(directory,recursive=TRUE))wildfire_copy(file.path(directory,f),file.path(widget,f))
 wildfire_assets(widget);wildfire_copy("scripts/wildfire-assets/wildfire-shared.js",file.path(widget,"wildfire-shared.js"))
 html<-wildfire_read(file.path(widget,"index.html"));html<-sub('<script src="wildfire.js"></script>','<script src="wildfire.js"></script><script src="wildfire-shared.js"></script>',html,fixed=TRUE);writeBin(charToRaw(html),file.path(widget,"index.html"));wildfire_seal(widget)
 for(f in c("explorer-context.js","explorer-context.css"))wildfire_copy(file.path("scripts/wildfire-assets",f),file.path(output,f))
 panel<-paste0('<details id="wildfire-panel" class="card"><summary>Wildfire events</summary><p class="muted small" id="wildfire-shared-caption"></p><iframe id="wildfire-frame" title="Wildfire map, activity filters, incident table and details" style="width:100%;height:1700px;border:0" loading="lazy"></iframe></details>')
 writeLines(panel,file.path(output,"wildfire-panel.html"),useBytes=TRUE)
 wildfire_explorer_summary(widget,dates,file.path(original,"streamflow"),file.path(output,"context"))
 for(f in wildfire_timeline_assets())wildfire_copy(f,file.path(output,"timeline-ui",basename(f)))
 pages<-wildfire_stage_pages(original,output)
 # The accepted seal describes unmodified pages, so keep it as evidence, not a trial validator.
 if(file.exists(file.path(output,"connected-release.json")))stop("Unexpected copied operational seal.")
 files<-list.files(output,recursive=TRUE)
 release<-list(schema_version=1L,staging_only=TRUE,code_commit=Sys.getenv("SWC_WILDFIRE_COMMIT"),source_seal=wildfire_hash(seal),latest=catalog$latest,dates=length(dates),years=years,pages=pages,requests=requests,
 files=lapply(files,function(f)list(path=f,sha256=wildfire_hash(file.path(output,f)))))
 wildfire_json(release,file.path(output,"wildfire-staging-release.json"));validate_wildfire_trial(output,source_dir)
}
validate_wildfire_trial <- function(output=wildfire_trial_root(),source_dir="site/_site/daily-explorer"){
 m<-jsonlite::read_json(file.path(output,"wildfire-staging-release.json"));stopifnot(m$schema_version==1L,isTRUE(m$staging_only),identical(as.integer(unlist(m$years)),c(2025L,2026L)))
 if(!identical(m$source_seal,wildfire_hash(file.path(source_dir,"connected/connected-release.json"))))stop("Rendered staging Explorer changed; rebuild trial.")
 for(f in m$files){if(!wildfire_safe_path(f$path)||!identical(f$sha256,wildfire_hash(file.path(output,f$path))))stop("Changed/unsafe wildfire trial file: ",f$path)}
 for(p in unlist(m$pages)){html<-wildfire_read(file.path(output,p));if(!grepl('wildfire-trial/explorer-context.js',html,fixed=TRUE))stop("Missing shared controls: ",p)
 if(p!="index.html"&&(!grepl('id="wildfire-panel"',html,fixed=TRUE)||!grepl('wildfire-centered.js',html,fixed=TRUE)))stop("Incomplete trial page: ",p)}
 for(f in wildfire_timeline_assets())if(!identical(wildfire_hash(f),wildfire_hash(file.path(output,"timeline-ui",basename(f)))))stop("Trial does not use the current reviewed timeline asset: ",f)
 for(p in setdiff(unlist(m$pages),"index.html")){
  html<-wildfire_read(file.path(output,p))
  for(hook in c('class="event-row-labels"','id="show-report-row"','id="show-hazard-row"','id="hazard-frame"','timeline-ui/hazards-explorer.js','timeline-ui/hazards-explorer.css'))if(!grepl(hook,html,fixed=TRUE))stop("Missing reviewed timeline integration: ",p," / ",hook)
 }
 message("PASS: reviewed timeline labels, hazard row and formatted hover assets match the current checkout on every trial page.")
 wildfire_validate<-validate_wildfire_pilot(file.path(output,"wildfire"))
 print(data.frame(status="PASS",dates=m$dates,latest=m$latest,pages=length(m$pages),archive_years=2L,requests=m$requests,bytes=sum(file.info(file.path(output,vapply(m$files,`[[`,character(1),"path")))$size)),row.names=FALSE)
 invisible(m)
}
