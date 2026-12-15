# Explicit recalculation; no downloads, cache updates or daily configuration changes.
source("R/station-summary-presets-pilot.R")
trials<-getOption("swc.station.presets.trials",1L)
stopifnot(length(trials)==1L,!is.na(trials),trials%in%1:5)
out<-getOption("swc.station.presets.output","data/diagnostics/station-summary-presets-pilot")
measurements<-lapply(seq_len(trials),function(trial){
  built<-build_station_summary_presets(out,force=TRUE,full_baseline=isTRUE(getOption("swc.station.presets.benchmark.baseline",FALSE)))
  cbind(trial=trial,snapshot=built$model$as_of,built$model$workload)
})
station_summary_presets_benchmark<-do.call(rbind,measurements)
utils::write.csv(station_summary_presets_benchmark,file.path(out,"benchmark-trials.csv"),row.names=FALSE)
print(station_summary_presets_benchmark,row.names=FALSE)
