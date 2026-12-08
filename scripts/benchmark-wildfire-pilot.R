source("R/wildfire-pilot.R")
# Full cache replay measures local processing separately from live source work.
wildfire_replay<-build_wildfire_pilot(download=FALSE,refresh=FALSE)
if(!identical(getOption("swc.wildfire.download",TRUE),FALSE)) {
  t<-Sys.time();ctx<-wildfire_context(download=TRUE,refresh=TRUE);s<-wildfire_sources();case<-wildfire_cases()[1,]
  fields<-c("OBJECTID","IrwinID","IncidentName","IncidentTypeCategory","IncidentTypeKind","POOState","POOCounty",
    "FireDiscoveryDateTime","ModifiedOnDateTime_dt","IncidentSize","PercentContained","FireOutDateTime",
    "ContainmentDateTime","FireCause","IncidentShortDescription","POOProtectingAgency","IsCpxChild","CpxName")
  points<-wildfire_query(s[["current"]],wildfire_where(case,current=TRUE),fields,ctx,TRUE)
  norm<-wildfire_normalize(points,s[["current"]],TRUE)
  polygons<-wildfire_query(s[["perimeters_current"]],wildfire_where(case,TRUE,TRUE),
    c("OBJECTID","poly_IRWINID","poly_PolygonDateTime","poly_DateCurrent","poly_GISAcres","poly_MapMethod"),ctx,TRUE)
  shape<-wildfire_perimeters(polygons,vapply(norm$incidents,`[[`,character(1),"id"))
  req<-do.call(rbind,ctx$rows)
  result<-data.frame(mode="current_snapshot_live",status="READY",incidents=length(norm$incidents),perimeters=length(shape$geo$features),
    requests=sum(!req$cached),download_bytes=sum(req$download_bytes),seconds=as.numeric(difftime(Sys.time(),t,units="secs")),checked_utc=wildfire_utc())
  write.csv(req,file.path(wildfire_root(),"incremental-requests.csv"),row.names=FALSE)
  write.csv(result,file.path(wildfire_root(),"incremental-benchmark.csv"),row.names=FALSE)
  print(result,row.names=FALSE)
  message("Current-only live benchmark; no historical redownload, site update or daily integration. Run the build script again to incorporate refreshed source caches in the viewer.")
}else message("Cache replay complete. Live current-only benchmark skipped because swc.wildfire.download=FALSE.")
