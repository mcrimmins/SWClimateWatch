# Isolated staging trial built from the VM's existing observation caches.
.presets_stage_source<-Filter(function(x)is.character(x)&&length(x)==1L&&grepl("station-summary-presets-staging[.]R$",x),lapply(sys.frames(),function(f)f$ofile))
.presets_stage_dir<-dirname(tail(.presets_stage_source,1)[[1L]])
source(file.path(.presets_stage_dir,"station-summary-presets-reuse.R"),local=TRUE)
source(file.path(.presets_stage_dir,"conditions-synopsis-impacts-staging.R"),local=TRUE)
rm(.presets_stage_source,.presets_stage_dir)

station_presets_staging_path <- function(path) {
  synopsis_stage_safe(path)&&(path%in%c("index.html","explorer.js","explorer.css","leaflet.js","leaflet.css","leaflet-package-LICENSE",
    "temperature-normals.js","temperature-normals.css","monthly-climatology.js","monthly-climatology.css","station-chart-tools.js",
    "station-explorer-data.csv","coverage-by-station.csv","coverage-summary.csv","workload.csv","new-day-benchmark.csv","benchmark-context.csv")||
    grepl("^station-details/[0-9]+[.]json$",path))
}
station_presets_staging_js <- function(text)station_presets_replace(text,
  "../../acis-stations/station-explorer-prototype/seasonal/index.html?",
  "/climate/watch-staging/stations/seasonal/index.html?")
station_presets_staging_required <- function()c("index.html","explorer.js","explorer.css","leaflet.js","leaflet.css","leaflet-package-LICENSE",
  "temperature-normals.js","temperature-normals.css","monthly-climatology.js","monthly-climatology.css","station-chart-tools.js",
  "station-explorer-data.csv","coverage-by-station.csv","coverage-summary.csv","workload.csv","new-day-benchmark.csv","benchmark-context.csv")

validate_station_presets_staging <- function(directory) {
  m<-impact_synopsis_read(file.path(directory,"station-presets-release.json"))
  stopifnot(m$kind=="isolated-station-summary-presets",m$schema==1L,m$stations==62L,m$periods==7L,
    isTRUE(m$validated_against_vm_control),grepl("^[a-f0-9]{40}$",m$commit))
  paths<-vapply(m$files,`[[`,character(1),"path")
  if(!all(station_presets_staging_required()%in%paths))stop("Missing required trial resources.")
  if(anyDuplicated(tolower(paths))||any(!vapply(paths,station_presets_staging_path,logical(1))))stop("Unexpected trial resource path.")
  actual<-list.files(directory,recursive=TRUE)
  if(!setequal(actual,c(paths,"station-presets-release.json")))stop("Unlisted or missing trial resource.")
  for(f in m$files) {
    p<-file.path(directory,f$path)
    if(!file.exists(p)||dir.exists(p)||synopsis_stage_link(p)||file.info(p)$size!=f$bytes||synopsis_stage_hash(p)!=f$sha256)stop("Trial resource changed: ",f$path)
  }
  csv<-utils::read.csv(file.path(directory,"station-explorer-data.csv"),stringsAsFactors=FALSE)
  stopifnot(nrow(csv)==434L,length(unique(csv$uid))==62L,!anyDuplicated(csv[c("uid","period")]),
    identical(unique(csv$as_of),m$snapshot),setequal(unique(csv$period),c("7day","30day","90day","6month","12month","monsoon","water_year")))
  stopifnot(setequal(paths[startsWith(paths,"station-details/")],paste0("station-details/",unique(csv$uid),".json")))
  for(period in c("monsoon","water_year")) {
    w<-station_preset_window(m$snapshot,period);part<-csv[csv$period==period,]
    stopifnot(nrow(part)==62L,all(part$period_start==as.character(w$start)),all(part$period_end==as.character(w$end)),all(part$period_days==w$days))
  }
  html<-paste(readLines(file.path(directory,"index.html"),encoding="UTF-8",warn=FALSE),collapse="\n")
  match<-regexpr('(?s)(?<=<script id="explorer-data" type="application/json">).*?(?=</script>)',html,perl=TRUE)
  payload<-jsonlite::fromJSON(regmatches(html,match),simplifyVector=TRUE)
  stopifnot(payload$as_of==m$snapshot,nrow(payload$stations)==434L)
  ix<-match(paste(csv$uid,csv$period),paste(payload$stations$uid,payload$stations$period))
  stopifnot(!anyNA(ix),identical(csv$period_start,payload$stations$period_start[ix]),identical(csv$period_end,payload$stations$period_end[ix]))
  for(uid in unique(csv$uid)) {
    file<-paste0("station-details/",uid,".json");stopifnot(file%in%paths)
    detail<-impact_synopsis_read(file.path(directory,file));stopifnot(detail$uid==uid,detail$as_of==m$snapshot)
  }
  js<-paste(readLines(file.path(directory,"explorer.js"),warn=FALSE),collapse="\n")
  stopifnot(grepl("/climate/watch-staging/stations/seasonal/index.html?",js,fixed=TRUE),!grepl("../../acis-stations/",js,fixed=TRUE))
  report<-utils::read.csv(file.path(directory,"new-day-benchmark.csv"),stringsAsFactors=FALSE)
  stopifnot(all(report$stations==62L),all(report$requests==0L),all(report$exact_fresh_control))
  advance<-report[report$phase=="new_day",];replay<-report[report$phase=="same_day_replay",]
  stopifnot(nrow(advance)>0L,nrow(replay)>0L,all(advance$snapshot==m$snapshot),all(advance$reference_hits==62L),
    all(advance$reference_built==0L),all(advance$water_year_built==62L),all(replay$monsoon_hits==62L),all(replay$water_year_hits==62L))
  context<-utils::read.csv(file.path(directory,"benchmark-context.csv"),stringsAsFactors=FALSE)
  stopifnot(nrow(context)==1L,context$target==m$snapshot,context$requests==0L)
  if(identical(station_preset_window(context$previous,"monsoon"),station_preset_window(context$target,"monsoon")))stopifnot(all(advance$monsoon_hits==62L))
  print(data.frame(status="PASS",snapshot=m$snapshot,stations=62L,periods=7L,rows=434L,requests=0L,
    new_day_seconds=max(advance$seconds),replay_seconds=max(replay$seconds)),row.names=FALSE)
  invisible(m)
}

prepare_station_presets_staging <- function(source,benchmark,output,commit) {
  if(!grepl("^[a-f0-9]{40}$",commit)||dir.exists(output))stop("Supply a full commit and a new trial directory.")
  # The builder/checker scripts verify all calculations and source hashes first.
  files<-list.files(source,recursive=TRUE)
  if(any(!vapply(files,station_presets_staging_path,logical(1))))stop("Unexpected source viewer resource.")
  for(p in files)synopsis_stage_copy(file.path(source,p),file.path(output,p))
  synopsis_stage_copy(file.path(dirname(source),"workload.csv"),file.path(output,"workload.csv"))
  for(p in c("new-day-benchmark.csv","benchmark-context.csv"))synopsis_stage_copy(file.path(benchmark,p),file.path(output,p))
  html<-paste(readLines(file.path(output,"index.html"),warn=FALSE,encoding="UTF-8"),collapse="\n")
  html<-gsub("Local cached-data pilot","Isolated staging trial",html,fixed=TRUE)
  writeLines(enc2utf8(html),file.path(output,"index.html"),useBytes=TRUE)
  js<-paste(readLines(file.path(output,"explorer.js"),warn=FALSE,encoding="UTF-8"),collapse="\n")
  writeLines(enc2utf8(station_presets_staging_js(js)),file.path(output,"explorer.js"),useBytes=TRUE)
  csv<-utils::read.csv(file.path(output,"station-explorer-data.csv"),stringsAsFactors=FALSE)
  paths<-list.files(output,recursive=TRUE)
  if(sum(file.info(file.path(output,paths))$size)>40e6)stop("Station trial exceeds 40 MB.")
  m<-list(kind="isolated-station-summary-presets",schema=1L,commit=commit,snapshot=unique(csv$as_of),stations=62L,periods=7L,
    validated_against_vm_control=TRUE,created_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),
    files=lapply(paths,function(p)list(path=p,bytes=unname(file.info(file.path(output,p))$size),sha256=synopsis_stage_hash(file.path(output,p)))))
  jsonlite::write_json(m,file.path(output,"station-presets-release.json"),auto_unbox=TRUE,pretty=TRUE)
  validate_station_presets_staging(output)
  invisible(output)
}
