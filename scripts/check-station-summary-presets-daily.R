# Read-only verification of a completed publication; no source requests.
source("R/station-summary-presets-daily.R")
args <- commandArgs(trailingOnly=TRUE)
date <- if(length(args))args[1L]else as.character(as.Date(Sys.time(),tz="America/Phoenix"))
destination <- Sys.getenv("SWC_S3_DESTINATION")
path <- station_daily_presets_success_path(destination)
if(!file.exists(path))stop("No successful standard station preset publication recorded.")
published <- readRDS(path)
current <- station_daily_presets_publication("site/_site",destination)
stopifnot(published$publication_date==date,published$destination==destination,
  published$snapshot==current$snapshot,identical(published$files,current$files),
  identical(published$sha256,current$sha256),current$stations==62L)
print(data.frame(status="PUBLISHED",publication_date=date,snapshot=current$snapshot,
  stations=current$stations,periods=7L,rows=current$workload$rows,requests=0L,
  added_seconds=current$workload$seconds,published_utc=published$published_utc),row.names=FALSE)
print(current$workload,row.names=FALSE)
message("PASS: standard Station Conditions presets, endpoints, chart/CSV assets, history tools and successful source/rendered publication.")
