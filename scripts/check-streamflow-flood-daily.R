source("R/streamflow-flood-daily.R")
source("R/streamflow-daily.R")
source("scripts/load-daily-explorer-connected.R")
source("R/daily-explorer-connected-staging.R")
expected_date<-flood_check_run_date(commandArgs(trailingOnly=TRUE))
status<-read.csv(file.path(flood_daily_root(),"workflow-status.csv"),stringsAsFactors=FALSE)
print(status,row.names=FALSE)
validate_flood_run_status(status,expected_date)
release<-validate_flood_daily_release()
release_status<-read.csv(file.path(flood_daily_root(),"release/build-summary.csv"),stringsAsFactors=FALSE)
validate_flood_run_status(release_status,expected_date)
if(!identical(status$checked_utc,release$built_utc)||!identical(status$daily_flow_cutoff,release$daily_flow_cutoff)||
   !identical(release_status$checked_utc,status$checked_utc))stop("Workflow report differs from the sealed completed release.")
message("Verifying the completed live run dated ",expected_date,". This check does not refresh observations.")
for(d in c("site/daily-explorer","site/_site/daily-explorer")){
  validate_connected_static(d);validate_streamflow_connected(d)
  m<-jsonlite::read_json(file.path(d,"connected/streamflow-release.json"))
  if(!isTRUE(m$flood_enabled)||!identical(as.integer(unlist(jsonlite::read_json(file.path(d,"connected/connected-release.json"))$archive_years)),c(2025L,2026L)))stop("Combined flood section or archive years missing.")
  p<-jsonlite::read_json(file.path(d,"connected/streamflow/flood-context.json"))
  if(p$built_utc!=release$built_utc||p$status!="READY"||p$daily_flow_cutoff!=m$cutoff)stop("Published flood snapshot differs from this daily release.")
  catalog<-jsonlite::read_json(file.path(d,"connected/connected-catalog.json"))
  for(f in unique(vapply(catalog$months,`[[`,character(1),"viewer"))){
    file<-file.path(d,"connected",f);html<-rawToChar(readBin(file,"raw",n=file.info(file)$size))
    if(!grepl('<details id="streamflow-panel" class="card streamflow-panel"><summary>Streamflow and flood context</summary>',html,fixed=TRUE)||
       grepl('id="flood-availability"',html,fixed=TRUE))stop("Combined information must be inside one collapsed Streamflow iframe: ",f)
  }
}
seals<-file.path(c("site/daily-explorer","site/_site/daily-explorer"),"connected/connected-release.json")
stopifnot(length(unique(unname(tools::md5sum(seals))))==1L)
message("PASS: one collapsed combined section, dated NOAA snapshots, all ",length(release$gauges)," gauges, both archive years and source/rendered seals.")
