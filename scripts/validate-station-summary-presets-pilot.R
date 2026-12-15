source("R/station-summary-presets-pilot.R")
validate_station_summary_presets(getOption("swc.station.presets.output","data/diagnostics/station-summary-presets-pilot"))
out<-getOption("swc.station.presets.output","data/diagnostics/station-summary-presets-pilot")
model<-readRDS(file.path(out,"model.rds"));context<-station_presets_context()
fields<-c("pcpn","pcpn_status","maxt","maxt_status","mint","mint_status")
for(uid in unique(model$rows$uid)) {
  rows<-model$rows[model$rows$uid==uid,];station<-rows[1L,,drop=FALSE]
  # Full cache schema/content was checked above. Current-value and chart checks
  # only need the selected observation span, not another full-record alignment.
  cache<-readRDS(context$acis_station_daily_cache_path(uid))
  detail<-jsonlite::read_json(file.path(out,"viewer/station-details",paste0(uid,".json")),simplifyVector=TRUE)
  first<-min(as.Date(c(rows$period_start,detail$daily$date)))
  cache$daily<-cache$daily[cache$daily$date>=first&cache$daily$date<=as.Date(model$as_of),,drop=FALSE]
  # Check the reused five-period values against their actual observation cache.
  for(period in context$acis_station_explorer_periods) {
    row<-rows[rows$period==period,];w<-context$acis_station_period_dates(model$as_of,period)
    for(variable in c("pcpn","tmean"))if(cache$as_of>=as.Date(model$as_of)) {
      actual<-context$acis_station_window_metric(cache$daily,variable,as.Date(model$as_of),w$days)
      stopifnot(isTRUE(all.equal(actual$value,row[[paste0(variable,"_value")]],tolerance=1e-10,check.attributes=FALSE)),actual$status==row[[paste0(variable,"_status")]])
    }else stopifnot(row[[paste0(variable,"_status")]]=="STALE")
  }
  current<-context$acis_station_explorer_daily_detail(station,cache,as.Date(model$as_of))
  ix<-match(detail$daily$date,current$daily$date)
  stopifnot(!anyNA(ix))
  for(field in fields)stopifnot(isTRUE(all.equal(detail$daily[[field]],current$daily[[field]][ix],tolerance=1e-6,check.attributes=FALSE)))
}
cat("PASS: existing five-period values and copied daily chart/export observations match all station caches.\n")
source("scripts/find-streamflow-test-node.R")
viewer<-file.path(getOption("swc.station.presets.output","data/diagnostics/station-summary-presets-pilot"),"viewer")
if(system2(find_streamflow_test_node(),c("scripts/test-station-summary-presets-pilot.cjs",shQuote(viewer)))!=0L)stop("Generated preset browser/CSV checks failed.")
station_summary_presets_verified<-list(directory=normalizePath(out,winslash="/",mustWork=TRUE),
  seal=unname(tools::md5sum(file.path(out,"release-checksums.csv"))))
