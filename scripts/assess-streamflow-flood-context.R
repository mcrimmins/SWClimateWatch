source("R/streamflow-flood-context.R")
streamflow_flood_assessment<-assess_flood_context(
  download=!identical(getOption("swc.flood.download",TRUE),FALSE),
  refresh=isTRUE(getOption("swc.flood.refresh",FALSE)),
  network=getOption("swc.flood.network","data/diagnostics/streamflow-network-pilot/viewer"))
message("Assessment is local only; no USGS refresh, site writes or publication.")
