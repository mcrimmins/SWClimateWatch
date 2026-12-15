source("R/station-summary-presets-reuse.R")
out<-impact_synopsis_output(getOption("swc.station.presets.reuse.output","data/diagnostics/station-summary-presets-reuse"))
control_dir<-getOption("swc.station.presets.control","data/diagnostics/station-summary-presets-pilot")
started<-proc.time()[["elapsed"]]
inputs<-utils::read.csv(file.path(control_dir,"input-checksums.csv"),stringsAsFactors=FALSE)
if(!identical(unname(tools::md5sum(inputs$path)),inputs$md5))stop("Fresh control inputs changed; rebuild/validate the original pilot before this benchmark.")
seals<-utils::read.csv(file.path(control_dir,"release-checksums.csv"),stringsAsFactors=FALSE)
for(i in seq_len(nrow(seals)))stopifnot(digest::digest(file=file.path(control_dir,seals$path[i]),algo="sha256",serialize=FALSE)==seals$sha256[i])
control<-readRDS(file.path(control_dir,"model.rds"));context<-station_presets_context()
stations<-context$acis_reference_station_table()
paths<-vapply(stations$uid,context$acis_station_daily_cache_path,character(1))
caches<-lapply(paths,readRDS)
input_read_seconds<-proc.time()[["elapsed"]]-started
target<-as.Date(control$as_of);prior<-target-1L
clip<-function(cache,end){cache$daily<-cache$daily[cache$daily$date<=end,,drop=FALSE];cache$as_of<-min(cache$as_of,end);cache}
previous<-lapply(caches,clip,end=prior);current<-lapply(caches,clip,end=target)
trials<-getOption("swc.station.presets.reuse.trials",1L);stopifnot(trials%in%1:3,length(trials)==1L)
reports<-list();last<-NULL
for(trial in seq_len(trials)) {
  directory<-tempfile(paste0("trial-",trial,"-"),tmpdir=out);dir.create(directory)
  seeded<-station_reuse_run(stations,previous,prior,directory)
  advanced<-station_reuse_run(stations,current,target,directory,baseline=control$baseline)
  replay<-station_reuse_run(stations,current,target,directory,baseline=control$baseline)
  expected<-control$rows[control$rows$period%in%c("monsoon","water_year"),]
  expected<-expected[match(paste(advanced$rows$uid,advanced$rows$period),paste(expected$uid,expected$period)),names(advanced$rows),drop=FALSE]
  rownames(expected)<-rownames(advanced$rows)<-rownames(replay$rows)<-NULL
  if(!isTRUE(all.equal(advanced$rows,expected,tolerance=1e-10,check.attributes=FALSE)))stop("New-day results differ from the independently validated fresh control: ",paste(all.equal(advanced$rows,expected,tolerance=1e-10,check.attributes=FALSE),collapse="; "))
  stopifnot(isTRUE(all.equal(replay$rows,advanced$rows,tolerance=1e-10)),advanced$summary$reference_hits==nrow(stations))
  w0<-station_preset_window(prior,"monsoon");w1<-station_preset_window(target,"monsoon")
  if(identical(w0,w1))stopifnot(advanced$summary$monsoon_hits==nrow(stations))
  stopifnot(replay$summary$monsoon_hits==nrow(stations),replay$summary$water_year_hits==nrow(stations))
  report<-rbind(cbind(phase="seed_previous_day",seeded$summary),cbind(phase="new_day",advanced$summary),cbind(phase="same_day_replay",replay$summary))
  reports[[trial]]<-cbind(trial=trial,report,exact_fresh_control=TRUE)
  last<-list(rows=advanced$rows,control=expected,cache_directory=directory,target=as.character(target))
}
station_presets_new_day_benchmark<-do.call(rbind,reports)
utils::write.csv(station_presets_new_day_benchmark,file.path(out,"new-day-benchmark.csv"),row.names=FALSE)
utils::write.csv(data.frame(input_read_seconds=input_read_seconds,reference_control_seconds=control$workload$added_seconds,
  control_recalculated_this_run=FALSE,previous=as.character(prior),target=as.character(target),requests=0L),file.path(out,"benchmark-context.csv"),row.names=FALSE)
saveRDS(last,file.path(out,"verified-model.rds"))
code<-c("R/station-summary-presets-reuse.R","scripts/benchmark-station-summary-presets-new-day.R")
inputs<-rbind(inputs,data.frame(path=normalizePath(c(code,file.path(control_dir,"model.rds")),winslash="/",mustWork=TRUE),md5=unname(tools::md5sum(c(code,file.path(control_dir,"model.rds"))))))
utils::write.csv(inputs,file.path(out,"input-checksums.csv"),row.names=FALSE)
files<-c("new-day-benchmark.csv","benchmark-context.csv","verified-model.rds","input-checksums.csv")
utils::write.csv(data.frame(path=files,sha256=vapply(file.path(out,files),function(p)digest::digest(file=p,algo="sha256",serialize=FALSE),character(1))),file.path(out,"release-checksums.csv"),row.names=FALSE)
print(station_presets_new_day_benchmark,row.names=FALSE)
cat("PASS: real cached one-day advance and replay match the independently validated fresh control; zero requests.\n")
