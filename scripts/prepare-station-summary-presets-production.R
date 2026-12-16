# Cached station-only preparation. No observation refresh or upload.
stopifnot(Sys.getenv("SWC_S3_DESTINATION")=="s3://cales-climate-reports/climate/watch/",
  tolower(Sys.getenv("SWC_STATION_SUMMARY_PRESETS"))=="true")
source("scripts/load-daily-publish.R")
context <- swc_daily_publish_station_context()
module <- context$swc_station_presets_module()
source_dir <- "data/diagnostics/acis-stations/station-explorer-prototype"
paths <- file.path(c(source_dir,"site/stations","site/_site/stations"),"station-explorer-data.csv")
stopifnot(all(file.exists(paths)),length(unique(unname(tools::md5sum(paths))))==1L)
baseline <- read.csv(paths[1L],stringsAsFactors=FALSE)
baseline <- baseline[baseline$period %in% module$station_daily_preset_periods[1:5],]
stations <- context$acis_reference_station_table()
stopifnot(length(unique(baseline$as_of))==1L,setequal(stations$uid,baseline$uid))
snapshot <- baseline$as_of[1L]
caches <- lapply(stations$uid,function(uid)
  context$acis_station_read_daily_cache(context$acis_station_daily_cache_path(uid),uid))
rows <- module$station_daily_preset_rows(stations,caches,snapshot,baseline)
audit_dir <- "data/diagnostics/acis-stations/reference-network/daily-audit"
audit <- context$audit_acis_station_publication(rows,
  read.csv(file.path(audit_dir,"summary.csv")),read.csv(file.path(audit_dir,"checks.csv")),
  read.csv("config/acis-station-publication-reviews.csv"))
stopifnot(sum(audit$summary$station_count)==nrow(rows)*6L)
context$write_acis_station_explorer_prototype(rows,source_dir,publication_products=audit$products)
publication_dir <- "data/diagnostics/acis-stations/publication-audit"
dir.create(publication_dir,recursive=TRUE,showWarnings=FALSE)
reports <- c(products="product-readiness.csv",quality_context="station-quality-context.csv",
  summary="readiness-summary.csv",threshold_sensitivity="threshold-sensitivity.csv")
for(key in names(reports))write.csv(audit[[key]],file.path(publication_dir,reports[[key]]),row.names=FALSE,na="")
context$station_history_refresh_assets(source_dir,source_dir)
module$station_daily_preset_validate_assets(source_dir)
context$swc_station_beta_stage(source_dir=source_dir)
module$station_daily_preset_validate_assets("site/stations")
stopifnot(identical(read.csv("site/stations/station-explorer-data.csv",stringsAsFactors=FALSE)$as_of,
  rep(snapshot,nrow(rows))))
message("PASS: production station presets prepared from existing observations, with original five periods and snapshot retained; no refresh or upload.")
