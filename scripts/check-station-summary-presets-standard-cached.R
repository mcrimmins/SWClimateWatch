# Optional local smoke build of the standard screened writer; no refresh or site writes.
source("R/station-summary-presets-daily.R")
context <- station_presets_context()
source("R/acis-station-publication-audit.R",local=context)
stations <- context$acis_reference_station_table()
base_dir <- file.path(context$swc_acis_station_dir,"station-explorer-prototype")
baseline <- read.csv(file.path(base_dir,"station-explorer-data.csv"),stringsAsFactors=FALSE)
baseline <- baseline[baseline$period %in% station_daily_preset_periods[1:5],]
stopifnot(length(unique(baseline$as_of))==1L,setequal(stations$uid,baseline$uid))
caches <- lapply(stations$uid,function(uid)context$acis_station_read_daily_cache(context$acis_station_daily_cache_path(uid),uid))
out <- "data/diagnostics/station-summary-presets-daily/local-check"
dir.create(out,recursive=TRUE,showWarnings=FALSE)
rows <- station_daily_preset_rows(stations,caches,baseline$as_of[1L],baseline,
  file.path(out,"reference-cache"),file.path(out,"workload.csv"))
audit_dir <- file.path(context$swc_acis_station_dir,"reference-network/daily-audit")
audit <- context$audit_acis_station_publication(rows,read.csv(file.path(audit_dir,"summary.csv")),
  read.csv(file.path(audit_dir,"checks.csv")),read.csv("config/acis-station-publication-reviews.csv"))
stopifnot(nrow(audit$products)==nrow(rows)*6L,sum(audit$summary$station_count)==nrow(audit$products))
viewer <- file.path(out,"viewer")
context$write_acis_station_explorer_prototype(rows,viewer,publication_products=audit$products)
dir.create(file.path(viewer,"station-details"),showWarnings=FALSE)
stopifnot(all(file.copy(file.path(base_dir,"station-details",paste0(stations$uid,".json")),file.path(viewer,"station-details"),overwrite=TRUE)))
source("scripts/find-streamflow-test-node.R")
stopifnot(system2(find_streamflow_test_node(),c("scripts/test-station-summary-presets-pilot.cjs",shQuote(viewer)))==0L)
print(read.csv(file.path(out,"workload.csv")),row.names=FALSE)
message("PASS: cached standard writer, all seven periods and publication-screen products; no station refresh, site staging or upload.")
