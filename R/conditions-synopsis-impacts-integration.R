# Diagnostic overlay only. The operational synopsis builder is not modified.
.impact_integration_source<-Filter(function(x)is.character(x)&&length(x)==1L&&grepl("conditions-synopsis-impacts-integration[.]R$",x),
  lapply(sys.frames(),function(f)f$ofile))
.impact_integration_dir<-dirname(tail(.impact_integration_source,1)[[1]])
for(.impact_module in c("conditions-synopsis-impacts-pilot.R","conditions-synopsis-evidence.R","conditions-synopsis-template.R"))
  source(file.path(.impact_integration_dir,.impact_module),local=TRUE)
rm(.impact_integration_source,.impact_integration_dir,.impact_module)

synopsis_integration_status <- function(evidence,impact) {
  if(!identical(evidence$snapshot_date,impact$window$date)||impact$window$days!=7L)
    stop("Climate and impact cutoffs must match, using a seven-day impact window.")
  recent<-evidence$recent$facts
  status<-function(product) {
    if(!is.data.frame(recent)||!nrow(recent))return("UNAVAILABLE")
    row<-recent[recent$product==product&recent$region=="AZNM",,drop=FALSE]
    if(!nrow(row))return("UNAVAILABLE")
    if(all(row$status=="AVAILABLE_CACHED"))"AVAILABLE_CACHED"else paste(unique(row$status),collapse="; ")
  }
  data.frame(date=evidence$snapshot_date,precipitation_7day=status("pcpn_total_07day"),
    temperature_7day=status("tmean_departure_07day"),
    snow=if(!isTRUE(evidence$snow_context$active))"INACTIVE_SEASON"else evidence$snow_context$status,
    snow_date=if(is.null(evidence$snow_context$date))NA_character_ else evidence$snow_context$date,
    reports_complete=impact$reports$complete,hazards_complete=impact$hazards$complete,
    flow_eligible=impact$flow$eligible,flow_configured=impact$flow$configured,
    wildfire_complete=impact$wildfire$complete,impact_highlights=length(impact$selected))
}

synopsis_integration_section <- function(evidence,impact,evidence_href="../../impacts/index.html") {
  s<-synopsis_integration_status(evidence,impact);esc<-impact_synopsis_escape
  bullets<-if(length(impact$selected))paste(vapply(impact$selected,function(b)paste0('<li>',esc(b$text),
    ' <small><a href="',esc(evidence_href),'#',esc(paste0(impact$window$date,"-",b$id)),'">Evidence and source record</a></small></li>'),character(1)),collapse="")else
    '<li>No supported impact highlight is selected. Missing coverage does not establish quiet conditions.</li>'
  if(!impact$reports$complete)bullets<-paste0(bullets,'<li class="note">Storm-report coverage is incomplete for this window; report highlights are withheld.</li>')
  paste0('<section id="impact-highlights"><h2>Reported extremes and impacts</h2><p class="note">',esc(impact_synopsis_window_label(impact$window)),'</p><ul>',bullets,
    '</ul><details class="note"><summary>Impact coverage and timing</summary><ul>',
    '<li>Storm reports: ',impact$reports$count,' reports in available files; ',impact$reports$available_days,'/',impact$reports$expected_days,
    ' UTC-day files complete. ',if(impact$reports$complete)'Complete cached interval.'else'Partial or unavailable; zero is not assumed.','</li>',
    '<li>NWS hazards: ',impact$hazards$count,' unique events in cached segments; ',if(impact$hazards$complete)'complete interval.'else'partial or unavailable interval.',
    ' Issued hazards describe warnings or potential impacts, not observed damage.</li>',
    '<li>Streamflow: ',impact$flow$eligible,'/',impact$flow$configured,' gauges support historical comparisons on ',esc(impact$flow$endpoint),
    '. ',if(impact$flow$eligible==0L)'No supported endpoint comparison is available; this does not mean zero flow.'else'Flow percentiles describe daily means, not instantaneous flood peaks.',
    ' Current NOAA stage thresholds are not applied to these historical discharge values.</li>',
    '<li>Wildfire: ',if(impact$wildfire$complete)paste(impact$wildfire$new,'incident records with discovery times in this interval.')else'Coverage unavailable for this interval; no inactivity claim.',
    ' Snapshot built ',esc(impact$wildfire$snapshot_built_utc),'. Latest acreage is not period burned area.</li>',
    '</ul><a href="',esc(evidence_href),'">Full impact evidence review</a></details></section>')
}

synopsis_integration_html <- function(baseline,evidence,impact,evidence_href="../../impacts/index.html",history_nav="") {
  # Insert one bounded section without changing the original climate bullets.
  marker<-'<details class="note"><summary>Reading this synopsis</summary>'
  if(length(strsplit(baseline,marker,fixed=TRUE)[[1L]])!=2L)stop("Baseline synopsis insertion point changed.")
  synopsis_integration_status(evidence,impact)
  html<-gsub('href="support/','href="baseline/support/',baseline,fixed=TRUE)
  html<-sub(marker,paste0(synopsis_integration_section(evidence,impact,evidence_href),marker),html,fixed=TRUE)
  nav<-paste0('<p class="note"><a href="../../index.html">All review dates</a> &middot; <a href="../../index.html#synopsis-history">Recent synopsis history</a> &middot; <a href="baseline/synopsis.html">Climate-only baseline</a> &middot; Local review; no publication or daily settings changed.</p>',history_nav)
  sub('<h1>Conditions synopsis</h1>',paste0('<h1>Conditions synopsis</h1>',nav),html,fixed=TRUE)
}

synopsis_history_dates <- function(latest,days=7L) {
  if(length(days)!=1L||is.na(days)||!days%in%c(0L,7L))stop("Choose zero or seven history days.")
  if(!days)return(character())
  as.character(as.Date(latest)-seq.int(0L,days-1L))
}
synopsis_history_available <- function(date,manifest=NULL,check_grids=TRUE) {
  if(check_grids&&all(file.exists(synopsis_grid_specs(".",date)$path)))return(TRUE)
  # A missing precomputed monthly grid need not hide a day whose daily inputs
  # support the existing seven-day summary. Never fetch or rebuild climatology.
  path<-"data/processed/prism/manifest.csv"
  if(is.null(manifest)) {
    if(!file.exists(path))return(FALSE)
    manifest<-utils::read.csv(path,stringsAsFactors=FALSE)
  }
  if(!all(c("product","aoi_id","variable","start_date","end_date","path")%in%names(manifest)))return(FALSE)
  rows<-manifest[manifest$product=="daily"&manifest$aoi_id=="az-nm-pad050"&file.exists(manifest$path),,drop=FALSE]
  dates<-as.character(seq(as.Date(date)-6L,as.Date(date),by="day"))
  all(vapply(c("pcpn","maxt","mint"),function(variable)all(vapply(dates,function(d)
    any(rows$variable==variable&rows$start_date<=d&rows$end_date>=d),logical(1))),logical(1)))
}
synopsis_history_validate <- function(directory) {
  model<-readRDS(file.path(directory,"snapshot.rds"))
  stopifnot(identical(model$kind,"saved-local-synopsis"),model$date==model$evidence$snapshot_date,
    model$date==model$impact$window$date)
  for(i in seq_len(nrow(model$files))) {
    path<-file.path(directory,model$files$path[i])
    if(!file.exists(path)||digest::digest(file=path,algo="sha256",serialize=FALSE)!=model$files$sha256[i])
      stop("Saved synopsis file missing or changed: ",path)
  }
  invisible(model)
}
synopsis_history_save <- function(out,m) {
  destination<-file.path(out,"history",m$date)
  if(dir.exists(destination)){synopsis_history_validate(destination);return("REUSED_SAVED")}
  dir.create(file.path(out,"history"),recursive=TRUE,showWarnings=FALSE)
  stage<-tempfile(paste0(".saving-",m$date,"-"),tmpdir=file.path(out,"history"))
  dir.create(stage);on.exit(if(dir.exists(stage))unlink(stage,recursive=TRUE),add=TRUE)
  evidence<-readRDS(file.path(out,m$evidence))
  source<-dirname(file.path(out,m$baseline))
  files<-list.files(source,recursive=TRUE,pattern="[.](html|png|json)$",full.names=TRUE)
  for(file in files) {
    relative<-substring(file,nchar(source)+2L);target<-file.path(stage,"baseline",relative)
    dir.create(dirname(target),recursive=TRUE,showWarnings=FALSE)
    if(!file.copy(file,target))stop("Could not save supporting resource: ",file)
  }
  dir.create(file.path(stage,"evidence"))
  writeLines(impact_synopsis_html(list(cases=list(m$impact))),file.path(stage,"evidence/index.html"),useBytes=TRUE)
  jsonlite::write_json(list(cases=list(m$impact)),file.path(stage,"evidence/evidence.json"),auto_unbox=TRUE,null="null",pretty=TRUE)
  # Supporting review HTML has standard resource links; retain local copies.
  for(file in c("build-summary.csv"))file.copy(file.path(out,"impacts",file),file.path(stage,"evidence",file))
  captured<-format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC")
  notice<-paste0('<p class="badge">Saved local reconstruction for ',m$date,'. Captured ',captured,
    '. Built retrospectively from cached records; this is not a previously published daily synopsis. This saved copy is retained when caches change.</p>')
  baseline<-synopsis_integration_read_html(file.path(out,m$baseline))
  html<-synopsis_integration_html(baseline,evidence,m$impact,evidence_href="evidence/index.html",history_nav=notice)
  writeLines(enc2utf8(html),file.path(stage,"synopsis.html"),useBytes=TRUE)
  files<-list.files(stage,recursive=TRUE,full.names=TRUE)
  hashes<-synopsis_integration_hash(files);hashes$path<-substring(hashes$path,nchar(stage)+2L)
  saveRDS(list(kind="saved-local-synopsis",date=m$date,captured_utc=captured,evidence=evidence,
    impact=m$impact,files=hashes),file.path(stage,"snapshot.rds"))
  synopsis_history_validate(stage)
  if(!file.rename(stage,destination))stop("Could not finalize saved synopsis; existing history was not replaced.")
  "SAVED_RECONSTRUCTION"
}
synopsis_history_links <- function(history,prefix="",current=NULL) {
  esc<-impact_synopsis_escape
  paste(vapply(seq_len(nrow(history)),function(i){r<-history[i,]
    if(is.na(r$path)||!nzchar(r$path))return(paste0('<span>',esc(r$date),' - unavailable</span>'))
    paste0('<a href="',esc(paste0(prefix,r$path)),'"',if(identical(current,r$date))' aria-current="date"'else'',
      '>',esc(r$date),'</a>')},character(1)),collapse=" &middot; ")
}

synopsis_integration_read_html <- function(path) paste(readLines(path,warn=FALSE,encoding="UTF-8"),collapse="\n")
synopsis_integration_hash <- function(paths) data.frame(path=paths,
  sha256=vapply(paths,function(p)digest::digest(file=p,algo="sha256",serialize=FALSE),character(1)),row.names=NULL)
synopsis_integration_paths <- function(x) {
  # Capture existing paths recorded by the baseline evidence, including source
  # rasters and station histories; labels and missing files are not made inputs.
  values<-unlist(x,recursive=TRUE,use.names=FALSE)
  values<-unique(as.character(values[!is.na(values)]))
  values<-values[grepl("[.](tif|csv|json|rds|yml)$",values,ignore.case=TRUE)]
  values[file.exists(values)&!dir.exists(values)]
}

synopsis_integration_dependencies <- function(evidence) {
  context<-new.env(parent=globalenv())
  for(file in c("config","acis-prism","process-prism","build-prism-climatology"))
    sys.source(file.path("R",paste0(file,".R")),envir=context)
  normal<-vapply(c("maxt","mint"),function(variable)context$prism_climatology_path(variable,
    "mean",context$swc_prism$normal_start,context$swc_prism$normal_end,
    method=context$prism_statistic_method("mean",context$swc_prism$centered_window_days),
    aoi_id=context$swc_prism$aoi_id,processed_dir=context$swc_paths$processed),character(1))
  candidates<-unique(c(evidence$station_extremes$candidates$uid,evidence$station_week$candidates$uid))
  histories<-file.path("data/processed/acis-stations/reference-network/daily",paste0(candidates,".rds"))
  code<-list.files("R",pattern="^conditions-synopsis-.*[.]R$",full.names=TRUE)
  files<-c(normal,histories,code,"data/diagnostics/acis-stations/publication-audit/product-readiness.csv")
  files[file.exists(files)]
}

build_synopsis_impacts_integration <- function(pilot_dir="data/diagnostics/synopsis-impacts-pilot",
    output_dir="data/diagnostics/synopsis-impacts-integration",include_latest=TRUE,history_days=7L) {
  started<-proc.time()[["elapsed"]];out<-impact_synopsis_output(output_dir)
  pilot_dir<-normalizePath(pilot_dir,winslash="/",mustWork=TRUE)
  if(out==pilot_dir||startsWith(pilot_dir,paste0(out,"/"))||startsWith(out,paste0(pilot_dir,"/")))stop("Keep integration and accepted pilot directories separate.")
  validate_synopsis_impacts_pilot(pilot_dir)
  accepted<-impact_synopsis_read(file.path(pilot_dir,"evidence.json"))
  plan<-do.call(rbind,lapply(accepted$cases,function(c)data.frame(label=c$label,date=c$window$date,days=c$window$days,source=c$source)))
  latest<-as.character(synopsis_latest_date(".",Sys.Date()))
  if(isTRUE(include_latest)) {
    if(!latest%in%plan$date)plan<-rbind(plan,data.frame(label="Latest cached climate and snow context",date=latest,days=7L,source="main"))
  }
  review_dates<-plan$date
  history_dates<-synopsis_history_dates(latest,history_days)
  history<-data.frame(date=history_dates,path=rep(NA_character_,length(history_dates)),
    status=rep("UNAVAILABLE",length(history_dates)),stringsAsFactors=FALSE)
  for(date in history$date) {
    saved<-file.path(out,"history",date)
    if(dir.exists(saved))synopsis_history_validate(saved)
    if(!date%in%plan$date&&!dir.exists(saved)&&synopsis_history_available(date))
      plan<-rbind(plan,data.frame(label="Recent daily synopsis",date=date,days=7L,source="main"))
  }
  if(anyDuplicated(plan$date))stop("Choose distinct review dates.")
  inputs<-c(file.path(pilot_dir,c("evidence.json","input-checksums.csv","release-checksums.csv")),
    "config/conditions-synopsis.yml","R/config.R","site/stations/station-explorer-data.csv",
    "data/processed/prism/manifest.csv","data/processed/snodas/manifest.csv")
  inputs<-inputs[file.exists(inputs)]
  build_synopsis_impacts_pilot(sources=accepted$sources$main,cases=plan,output_dir=file.path(out,"impacts"))
  impacts<-impact_synopsis_read(file.path(out,"impacts/evidence.json"));models<-list();summary<-list()
  for(i in seq_len(nrow(plan))) {
    date<-plan$date[i];directory<-file.path(out,"cases",date);baseline<-file.path(directory,"baseline")
    message("Build matching climate synopsis: ",date)
    evidence<-build_conditions_synopsis_evidence(snapshot_date=date,output_dir=baseline)
    draft<-build_conditions_synopsis_draft(evidence,output_dir=baseline,track_preview=FALSE)
    impact<-impacts$cases[[i]]
    status<-synopsis_integration_status(evidence,impact)
    saveRDS(evidence,file.path(baseline,"integration-evidence.rds"))
    original<-synopsis_integration_read_html(draft$path)
    combined<-synopsis_integration_html(original,evidence,impact)
    writeLines(enc2utf8(combined),file.path(directory,"synopsis.html"),useBytes=TRUE)
    summary[[i]]<-cbind(label=plan$label[i],status)
    inputs<-c(inputs,synopsis_integration_paths(evidence),synopsis_integration_dependencies(evidence))
    models[[i]]<-list(date=date,label=plan$label[i],climate_signature=evidence$signature,
      impact=impact,baseline=paste0("cases/",date,"/baseline/synopsis.html"),
      evidence=paste0("cases/",date,"/baseline/integration-evidence.rds"),page=paste0("cases/",date,"/synopsis.html"))
  }
  for(i in seq_len(nrow(history))) {
    date<-history$date[i];found<-which(vapply(models,function(m)m$date==date,logical(1)))
    if(length(found))history$status[i]<-synopsis_history_save(out,models[[found[1L]]]) else
      if(dir.exists(file.path(out,"history",date))){synopsis_history_validate(file.path(out,"history",date));history$status[i]<-"REUSED_SAVED"}
    if(history$status[i]!="UNAVAILABLE")history$path[i]<-paste0("history/",date,"/synopsis.html")
  }
  utils::write.csv(history,file.path(out,"history.csv"),row.names=FALSE,na="")
  for(m in models) {
    e<-readRDS(file.path(out,m$evidence));base<-synopsis_integration_read_html(file.path(out,m$baseline))
    nav<-if(nrow(history))paste0('<details class="note"><summary>Last seven synopsis dates</summary><p>',
      synopsis_history_links(history,prefix="../../",current=m$date),'</p><p>Anchored to the latest cached data date, not today.</p></details>')else""
    writeLines(enc2utf8(synopsis_integration_html(base,e,m$impact,history_nav=nav)),file.path(out,m$page),useBytes=TRUE)
  }
  statuses<-do.call(rbind,summary);utils::write.csv(statuses,file.path(out,"case-summary.csv"),row.names=FALSE)
  esc<-impact_synopsis_escape
  index<-paste0('<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Combined synopsis \u2014 local review</title>',
    '<style>body{font:17px/1.6 system-ui;max-width:900px;margin:30px auto;padding:20px;color:#26383f;background:#f2f5f5}li{margin:20px 0}a{color:#08718b}</style>',
    '<h1>Conditions synopsis with impact highlights</h1><p>Local cached-data review. Each page uses one matching cutoff for the unchanged climate template and new seven-day impact section. Source-specific reporting windows and missing coverage remain explicit.</p><ul>',
    paste(vapply(Filter(function(m)m$date%in%review_dates,models),function(m)paste0('<li><a href="',esc(m$page),'">',esc(m$label),' \u2014 ',esc(m$date),'</a></li>'),character(1)),collapse=""),
    '</ul><section id="synopsis-history"><h2>Last seven synopsis dates</h2><p>',synopsis_history_links(history),
    '</p><p>Through ',esc(latest),', the latest cached data date. These saved local reconstructions are not previously published daily synopses. Missing dates remain unavailable; older saved copies are kept.</p></section>',
    '<p>The winter comparison is quieter in storm reports, not necessarily in every source. The latest cached snapshot provides snow-season context; impact sources can have shorter coverage.</p>',
    '<p><a href="case-summary.csv">Coverage table</a> \u00b7 <a href="build-summary.csv">Build measurements</a> \u00b7 <a href="impacts/index.html">All impact evidence</a></p></html>')
  writeLines(enc2utf8(index),file.path(out,"index.html"),useBytes=TRUE)
  saveRDS(list(kind="local-synopsis-impacts-integration",requests=0L,cases=models,history=history,latest=latest),file.path(out,"integration-model.rds"))
  inputs<-unique(normalizePath(inputs,winslash="/",mustWork=TRUE))
  inputs<-inputs[!startsWith(inputs,paste0(out,"/"))]
  utils::write.csv(synopsis_integration_hash(inputs),file.path(out,"input-checksums.csv"),row.names=FALSE)
  files<-list.files(out,recursive=TRUE,full.names=TRUE)
  files<-files[!basename(files)%in%c("release-checksums.csv","build-summary.csv")]
  hashes<-synopsis_integration_hash(files);hashes$path<-substring(hashes$path,nchar(out)+2L)
  utils::write.csv(hashes,file.path(out,"release-checksums.csv"),row.names=FALSE)
  report<-data.frame(status="READY",cases=nrow(plan),requests=0L,files=nrow(hashes),
    output_bytes=sum(file.info(files)$size),seconds=proc.time()[["elapsed"]]-started)
  utils::write.csv(report,file.path(out,"build-summary.csv"),row.names=FALSE)
  print(report,row.names=FALSE);invisible(list(directory=out,summary=report,cases=statuses))
}

validate_synopsis_impacts_integration <- function(directory="data/diagnostics/synopsis-impacts-integration") {
  for(spec in c("release-checksums.csv","input-checksums.csv")) {
    hashes<-utils::read.csv(file.path(directory,spec),stringsAsFactors=FALSE)
    for(i in seq_len(nrow(hashes))) {
      path<-if(spec=="release-checksums.csv")file.path(directory,hashes$path[i])else hashes$path[i]
      if(!file.exists(path)||digest::digest(file=path,algo="sha256",serialize=FALSE)!=hashes$sha256[i])stop("Missing or changed integration input/output: ",path)
    }
  }
  validate_synopsis_impacts_pilot(file.path(directory,"impacts"))
  model<-readRDS(file.path(directory,"integration-model.rds"))
  stopifnot(identical(model$kind,"local-synopsis-impacts-integration"),model$requests==0L)
  for(m in model$cases) {
    e<-readRDS(file.path(directory,m$evidence));stopifnot(identical(e$signature,m$climate_signature),e$snapshot_date==m$date)
    base<-synopsis_integration_read_html(file.path(directory,m$baseline))
    nav<-if(nrow(model$history))paste0('<details class="note"><summary>Last seven synopsis dates</summary><p>',
      synopsis_history_links(model$history,prefix="../../",current=m$date),'</p><p>Anchored to the latest cached data date, not today.</p></details>')else""
    expected<-synopsis_integration_html(base,e,m$impact,history_nav=nav)
    actual<-synopsis_integration_read_html(file.path(directory,m$page))
    if(!identical(charToRaw(enc2utf8(expected)),charToRaw(enc2utf8(actual))))
      stop("Combined synopsis HTML differs for ",m$date,". Rebuild with scripts/build-synopsis-impacts-integration.R, then validate again.")
    # Every numerical climate bullet retains its existing evidence page.
    draft<-impact_synopsis_read(file.path(dirname(file.path(directory,m$baseline)),"draft-evidence.json"))
    for(b in draft$blocks)if(!is.null(b$support_link))stopifnot(file.exists(file.path(dirname(file.path(directory,m$baseline)),b$support_link)))
    if(!is.null(e$snow_context$date))stopifnot(e$snow_context$date<=m$date)
  }
  stopifnot(identical(model$history$date,synopsis_history_dates(model$latest,nrow(model$history))))
  for(i in seq_len(nrow(model$history)))if(model$history$status[i]!="UNAVAILABLE") {
    snapshot<-synopsis_history_validate(file.path(directory,"history",model$history$date[i]))
    stopifnot(snapshot$date==model$history$date[i])
  }
  status<-data.frame(status="PASS",cases=length(model$cases),requests=0L,matching_cutoffs=TRUE,baseline_sections_preserved=TRUE)
  print(status,row.names=FALSE);invisible(status)
}
