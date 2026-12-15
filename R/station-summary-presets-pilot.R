# Local-only seasonal summary experiment. Standard station modules stay unchanged.
.preset_sources<-Filter(function(x)is.character(x)&&length(x)==1L&&grepl("station-summary-presets-pilot[.]R$",x),lapply(sys.frames(),function(f)f$ofile))
.preset_module_dir<-dirname(tail(.preset_sources,1)[[1L]])
source(file.path(.preset_module_dir,"conditions-synopsis-impacts-pilot.R"),local=TRUE)
station_presets_module_dir<-.preset_module_dir
rm(.preset_sources,.preset_module_dir)

station_preset_window <- function(snapshot,period) {
  snapshot<-as.Date(snapshot)
  stopifnot(length(snapshot)==1L,!is.na(snapshot),period%in%c("monsoon","water_year"))
  year<-as.integer(format(snapshot,"%Y"));md<-format(snapshot,"%m-%d")
  if(period=="monsoon") {
    year<-year-as.integer(md<"06-15")
    start<-as.Date(sprintf("%d-06-15",year));finish<-as.Date(sprintf("%d-09-30",year))
    end<-min(snapshot,finish);label<-paste("Monsoon",year)
  } else {
    year<-year+as.integer(md>="10-01")
    start<-as.Date(sprintf("%d-10-01",year-1L));finish<-as.Date(sprintf("%d-09-30",year))
    end<-snapshot;label<-paste("Water year",year)
  }
  state<-if(end<finish)"TO_DATE"else"COMPLETE"
  list(start=start,end=end,days=as.integer(end-start)+1L,year=year,state=state,
    label=paste0(label,if(state=="TO_DATE")" to date"else""))
}
station_presets_context <- function(expanded=FALSE) {
  context<-new.env(parent=globalenv())
  for(module in c("config.R","acis-station-inventory.R","acis-station-daily-pilot.R","map-southwest.R",
    "acis-station-current-prototype.R","acis-station-explorer-prototype.R"))source(file.path(station_presets_module_dir,module),local=context)
  if(expanded) {
    original<-context$acis_station_period_dates
    context$acis_station_explorer_periods<-c(context$acis_station_explorer_periods,"monsoon","water_year")
    context$acis_station_period_dates<-function(as_of,period) {
      if(period%in%c("monsoon","water_year"))station_preset_window(as_of,period)else original(as_of,period)
    }
    reference<-context$acis_station_reference_windows
    context$acis_station_reference_windows<-function(daily,variable,as_of,days=30L,period=NULL) {
      result<-reference(daily,variable,as_of,days,period)
      # Match Feb 29 to Feb 28 in non-leap comparison years, retaining Feb 29
      # in historical leap years and in the actual observed period.
      if(!is.null(period)&&period%in%c("monsoon","water_year")&&format(as.Date(as_of),"%m-%d")=="02-29") {
        other<-reference(daily,variable,as.Date(as_of)-1L,days,period)
        leap<-other$year%%4L==0L&(other$year%%100L!=0L|other$year%%400L==0L)
        result<-rbind(result,other[!leap,,drop=FALSE]);result<-result[order(result$year),,drop=FALSE]
      }
      result
    }
  }
  context
}
station_presets_replace <- function(text,from,to) {
  if(!grepl(from,text,fixed=TRUE))stop("Station preview adapter needs review; missing anchor: ",from)
  gsub(from,to,text,fixed=TRUE)
}
station_presets_browser <- function(text) {
  text<-station_presets_replace(text,'"6month": "6-month", "12month": "12-month" };',
    '"6month": "6-month", "12month": "12-month", monsoon: "Monsoon", water_year: "Water year" };\n  for (const p of payload.periods) if (p.label) periodLabels[p.id] = p.label;')
  for(bounds in c("precipitationBounds","precipitationDepartureBounds","temperatureDepartureBounds"))text<-station_presets_replace(text,
    paste0(bounds,"[periodEl.value]"),paste0("(",bounds,"[periodEl.value] || ",bounds,"[periodEl.value === 'monsoon' ? '90day' : '12month'])"))
  text<-station_presets_replace(text,'date(payload.as_of)','date(period.end || payload.as_of)')
  text<-station_presets_replace(text,'date(station.as_of)','date(station.period_end || station.as_of)')
  text<-station_presets_replace(text,'day.date <= station.as_of','day.date <= (station.period_end || station.as_of)')
  text<-station_presets_replace(text,'src="seasonal/index.html?',
    'src="../../acis-stations/station-explorer-prototype/seasonal/index.html?')
  text
}
station_presets_exports <- function(text) {
  text<-station_presets_replace(text,'day.date<=station.as_of','day.date<=(station.period_end||station.as_of)')
  text<-station_presets_replace(text,'station.period_start,station.as_of,day.date','station.period_start,(station.period_end||station.as_of),day.date')
  station_presets_replace(text,'${station.as_of}.csv','${station.period_end||station.as_of}.csv')
}
station_presets_calculate <- function(stations,caches,as_of,baseline=NULL) {
  context<-station_presets_context();expanded<-station_presets_context(TRUE)
  started<-proc.time()[["elapsed"]]
  baseline_reused<-!is.null(baseline)
  if(!baseline_reused)baseline<-context$acis_station_explorer_rows(stations,as_of,caches=caches)
  baseline_seconds<-if(baseline_reused)NA_real_ else proc.time()[["elapsed"]]-started
  # Freeze statistics remain snapshot-based and identical for every selection.
  # Reuse the already calculated baseline values rather than recalculate them.
  expanded$acis_station_freeze_season<-function(...)list(count=NA_integer_,normal=NA_real_,anomaly=NA_real_,normal_years=0L,start=NA_character_,end=NA_character_)
  preset_times<-numeric();added<-list()
  freeze<-grep("^freeze_",names(baseline),value=TRUE)
  for(period in c("monsoon","water_year")) {
    w<-station_preset_window(as_of,period);started<-proc.time()[["elapsed"]]
    rows<-expanded$acis_station_explorer_rows(stations,w$end,caches=caches,periods=period)
    rows$as_of<-as.character(as_of)
    for(field in freeze)rows[[field]]<-baseline[[field]][match(rows$uid,baseline$uid)]
    rows$period_end<-as.character(w$end)
    added[[period]]<-rows;preset_times[period]<-proc.time()[["elapsed"]]-started
  }
  baseline$period_end<-baseline$as_of
  baseline<-baseline[,names(added$monsoon),drop=FALSE]
  rows<-rbind(baseline,added$monsoon,added$water_year)
  list(rows=rows,baseline=baseline,as_of=as.character(as_of),
    workload=data.frame(stations=nrow(stations),baseline_periods=5L,expanded_periods=7L,
      baseline_rows=nrow(baseline),expanded_rows=nrow(rows),baseline_reused=baseline_reused,baseline_seconds=baseline_seconds,
      monsoon_seconds=unname(preset_times["monsoon"]),water_year_seconds=unname(preset_times["water_year"]),
      added_seconds=sum(preset_times),expanded_seconds=baseline_seconds+sum(preset_times),requests=0L))
}
build_station_summary_presets <- function(output="data/diagnostics/station-summary-presets-pilot",force=FALSE,full_baseline=FALSE) {
  started<-proc.time()[["elapsed"]];out<-impact_synopsis_output(output)
  context<-station_presets_context();expanded<-station_presets_context(TRUE)
  inventory<-file.path(context$swc_acis_station_dir,"reference-network/daily-audit/stations.csv")
  stations<-context$acis_reference_station_table(inventory)
  paths<-vapply(stations$uid,context$acis_station_daily_cache_path,character(1))
  caches<-lapply(seq_len(nrow(stations)),function(i)context$acis_station_read_daily_cache(paths[i],stations$uid[i]))
  if(any(vapply(caches,is.null,logical(1))))stop("All reviewed station observation caches are required; no requests are made by this pilot.")
  as_of<-context$acis_station_explorer_page_date(caches)
  source<-file.path(context$swc_acis_station_dir,"station-explorer-prototype")
  old<-utils::read.csv(file.path(source,"station-explorer-data.csv"),stringsAsFactors=FALSE)
  if(!identical(unique(old$as_of),as.character(as_of))||!setequal(unique(old$uid),stations$uid))stop("Existing local station details must match the cached snapshot and roster; rebuild the local Station Conditions preview first.")
  selected<-file.path(source,"station-details",paste0(stations$uid,".json"))
  if(any(!file.exists(selected)))stop("Missing existing station detail files.")
  code<-c("R/station-summary-presets-pilot.R","R/acis-station-explorer-prototype.R","R/acis-station-current-prototype.R",
    "scripts/station-explorer-assets/explorer.js","scripts/station-explorer-assets/station-chart-tools.js","scripts/station-explorer-assets/index.html")
  inputs<-unique(c(inventory,paths,file.path(source,"station-explorer-data.csv"),selected,code))
  inputs<-data.frame(path=normalizePath(inputs,winslash="/",mustWork=TRUE),md5=unname(tools::md5sum(inputs)))
  key<-digest::digest(list(inputs,full_baseline),algo="sha256");cache<-file.path(out,paste0("summary-",key,".rds"));sidecar<-paste0(cache,".sha256")
  reused<-!force&&file.exists(cache)&&file.exists(sidecar)&&identical(digest::digest(file=cache,algo="sha256",serialize=FALSE),readLines(sidecar,warn=FALSE))
  if(reused)model<-readRDS(cache)else {
    model<-withr::with_envvar(c(SWC_TIMING_ENABLED="false"),station_presets_calculate(stations,caches,as_of,if(full_baseline)NULL else old))
    saveRDS(model,cache);writeLines(digest::digest(file=cache,algo="sha256",serialize=FALSE),sidecar)
  }
  viewer<-file.path(out,"viewer");dir.create(viewer,showWarnings=FALSE)
  expanded$write_acis_station_explorer_prototype(model$rows,viewer)
  for(p in selected) {
    relative<-substring(gsub("\\","/",p,fixed=TRUE),nchar(gsub("\\","/",source,fixed=TRUE))+2L)
    target<-file.path(viewer,relative);dir.create(dirname(target),recursive=TRUE,showWarnings=FALSE)
    stopifnot(file.copy(p,target,overwrite=TRUE))
  }
  js<-paste(readLines(file.path(viewer,"explorer.js"),warn=FALSE,encoding="UTF-8"),collapse="\n")
  writeLines(enc2utf8(station_presets_browser(js)),file.path(viewer,"explorer.js"),useBytes=TRUE)
  js<-paste(readLines(file.path(viewer,"station-chart-tools.js"),warn=FALSE,encoding="UTF-8"),collapse="\n")
  writeLines(enc2utf8(station_presets_exports(js)),file.path(viewer,"station-chart-tools.js"),useBytes=TRUE)
  html<-paste(readLines(file.path(viewer,"index.html"),warn=FALSE,encoding="UTF-8"),collapse="\n")
  match<-regexpr('(?s)(?<=<script id="explorer-data" type="application/json">).*?(?=</script>)',html,perl=TRUE)
  payload<-jsonlite::fromJSON(regmatches(html,match),simplifyVector=FALSE)
  payload$periods<-lapply(expanded$acis_station_explorer_periods,function(period){w<-expanded$acis_station_period_dates(as_of,period)
    list(id=period,start=as.character(w$start),end=as.character(w$end),days=w$days,
      label=if(is.null(w$label))NULL else w$label)})
  regmatches(html,match)<-gsub("<","\\u003c",as.character(jsonlite::toJSON(payload,auto_unbox=TRUE,null="null",na="null",digits=7)),fixed=TRUE)
  html<-station_presets_replace(html,'<option value="12month">12 months</option>',
    '<option value="12month">12 months</option><option value="monsoon">Monsoon</option><option value="water_year">Water year to date</option>')
  html<-station_presets_replace(html,'<p>Source: RCC-ACIS station observations.',
    '<p>Monsoon is June 15–September 30: season to date while active, otherwise the latest completed season. Water year begins October 1 and ends on the snapshot date. Dates and year are explicit. Comparisons match those calendar endpoints; February 29 uses February 28 in non-leap reference years. Freeze statistics remain snapshot-based, independently of the summary preset. Local cached-data pilot; no daily changes or source refresh.</p><p>Source: RCC-ACIS station observations.')
  writeLines(enc2utf8(html),file.path(viewer,"index.html"),useBytes=TRUE)
  saveRDS(model,file.path(out,"model.rds"));utils::write.csv(inputs,file.path(out,"input-checksums.csv"),row.names=FALSE)
  utils::write.csv(model$workload,file.path(out,"workload.csv"),row.names=FALSE)
  summary<-data.frame(status="READY",snapshot=as.character(as_of),stations=nrow(stations),periods=7L,rows=nrow(model$rows),
    requests=0L,summary_cache_reused=reused,build_seconds=proc.time()[["elapsed"]]-started)
  utils::write.csv(summary,file.path(out,"build-summary.csv"),row.names=FALSE)
  files<-c("model.rds","input-checksums.csv","workload.csv","build-summary.csv",paste0("viewer/",list.files(viewer,recursive=TRUE)))
  utils::write.csv(data.frame(path=files,sha256=vapply(file.path(out,files),function(p)digest::digest(file=p,algo="sha256",serialize=FALSE),character(1))),file.path(out,"release-checksums.csv"),row.names=FALSE)
  print(summary,row.names=FALSE);print(model$workload,row.names=FALSE)
  invisible(list(directory=out,model=model,summary=summary))
}

validate_station_summary_presets <- function(output="data/diagnostics/station-summary-presets-pilot") {
  inputs<-utils::read.csv(file.path(output,"input-checksums.csv"),stringsAsFactors=FALSE)
  if(any(!file.exists(inputs$path))||!identical(unname(tools::md5sum(inputs$path)),inputs$md5))stop("Pilot input changed; rebuild the station presets.")
  files<-utils::read.csv(file.path(output,"release-checksums.csv"),stringsAsFactors=FALSE)
  for(i in seq_len(nrow(files)))if(!file.exists(file.path(output,files$path[i]))||digest::digest(file=file.path(output,files$path[i]),algo="sha256",serialize=FALSE)!=files$sha256[i])stop("Pilot output missing or changed: ",files$path[i])
  model<-readRDS(file.path(output,"model.rds"));rows<-model$rows;context<-station_presets_context()
  stopifnot(!anyDuplicated(rows[c("uid","period")]),nrow(rows)==length(unique(rows$uid))*7L)
  for(period in c("monsoon","water_year")) {
    w<-station_preset_window(model$as_of,period);part<-rows[rows$period==period,]
    stopifnot(all(part$period_start==as.character(w$start)),all(part$period_end==as.character(w$end)),all(part$period_days==w$days))
    for(i in seq_len(nrow(part))) {
      cache<-context$acis_station_read_daily_cache(context$acis_station_daily_cache_path(part$uid[i]),part$uid[i])
      for(variable in c("pcpn","tmean")) {
        if(cache$as_of<w$end)stopifnot(part[[paste0(variable,"_status")]][i]=="STALE",is.na(part[[paste0(variable,"_value")]][i]))else{
          observed<-context$acis_station_window_metric(cache$daily,variable,w$end,w$days)
          stopifnot(isTRUE(all.equal(observed$value,part[[paste0(variable,"_value")]][i],tolerance=1e-10,check.attributes=FALSE)),observed$status==part[[paste0(variable,"_status")]][i])
        }
      }
      detail<-jsonlite::read_json(file.path(output,"viewer/station-details",paste0(part$uid[i],".json")),simplifyVector=TRUE)
      stopifnot(detail$as_of==model$as_of,all(as.character(seq(w$start,w$end,by="day"))%in%detail$daily$date))
    }
  }
  print(data.frame(status="PASS",stations=length(unique(rows$uid)),periods=7L,requests=0L,
    independent_metric_checks=length(unique(rows$uid))*4L),row.names=FALSE)
  invisible(TRUE)
}
