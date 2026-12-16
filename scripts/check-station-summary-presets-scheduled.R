# Requires evidence of the normal station updater, rather than site-only promotion.
station_presets_verify_scheduled <- function(last,published,work_modified,date,promoted_utc) {
  started <- as.POSIXct(last$run_utc,format="%Y-%m-%d %H:%M:%S UTC",tz="UTC")
  stopifnot(nrow(last)==1L,!is.na(started),
  started>as.POSIXct(promoted_utc,format="%Y-%m-%dT%H:%M:%SZ",tz="UTC"),
  as.character(as.Date(started,tz="America/Phoenix"))==date,
  last$target_date==as.character(as.Date(date)-1L),
  last$status %in% c("UPDATED","UPDATED_WITH_STALE_STATIONS"),
  last$stations==62L,last$station_date==published$snapshot,
  work_modified>=started,
  as.POSIXct(published$published_utc,format="%Y-%m-%dT%H:%M:%SZ",tz="UTC")>=started)
  invisible(TRUE)
}
if(sys.nframe()==0L) {
  source("scripts/check-station-summary-presets-daily.R")
  runs <- read.csv("data/diagnostics/acis-stations/beta-update-runs.csv",stringsAsFactors=FALSE)
  last <- tail(runs,1L)
  work <- "data/diagnostics/station-summary-presets-daily/workload.csv"
  promoted <- readRDS("data/diagnostics/station-summary-presets-daily/production-promotion.rds")
  station_presets_verify_scheduled(last,published,file.info(work)$mtime,date,promoted$promoted_utc)
  print(last[,intersect(c("status","target_date","station_date","stations","mapped",
    "pending_caches","refresh_failures","elapsed_seconds"),names(last)),drop=FALSE],row.names=FALSE)
  message("PASS: normal scheduled station update rebuilt the seven-period snapshot before successful publication.")
}
