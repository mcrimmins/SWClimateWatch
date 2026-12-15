source("R/station-summary-presets-reuse.R")
out<-impact_synopsis_output(getOption("swc.station.presets.reuse.preview","data/diagnostics/station-summary-presets-reuse-preview"))
local_builder<-new.env(parent=globalenv())
source("R/station-summary-presets-pilot.R",local=local_builder)
local_builder$station_presets_calculate<-function(stations,caches,as_of,baseline=NULL) {
  if(is.null(baseline))stop("The reuse preview requires the existing five-period snapshot.")
  cache_directory<-impact_synopsis_output(getOption("swc.station.presets.reference.cache",file.path(out,"reusable")))
  result<-station_reuse_run(stations,caches,as_of,cache_directory,baseline=baseline)
  baseline$period_end<-baseline$as_of
  baseline<-baseline[,names(result$rows),drop=FALSE]
  list(rows=rbind(baseline,result$rows),baseline=baseline,as_of=as.character(as_of),
    workload=cbind(result$summary,baseline_reused=TRUE,baseline_seconds=NA_real_,added_seconds=result$summary$seconds))
}
# Bypass the old whole-snapshot shortcut: exercise the new per-reference and
# per-period keys every build, including after an observation append.
station_summary_presets_reuse_preview<-local_builder$build_station_summary_presets(out,force=TRUE)
inputs<-read.csv(file.path(out,"input-checksums.csv"),stringsAsFactors=FALSE)
code<-c("R/station-summary-presets-reuse.R","scripts/build-station-summary-presets-reuse-preview.R")
inputs<-rbind(inputs,data.frame(path=normalizePath(code,winslash="/",mustWork=TRUE),md5=unname(tools::md5sum(code))))
write.csv(inputs,file.path(out,"input-checksums.csv"),row.names=FALSE)
files<-read.csv(file.path(out,"release-checksums.csv"),stringsAsFactors=FALSE)
files$sha256<-vapply(file.path(out,files$path),function(p)digest::digest(file=p,algo="sha256",serialize=FALSE),character(1))
write.csv(files,file.path(out,"release-checksums.csv"),row.names=FALSE)
options(swc.station.presets.output=out)
