source("R/streamflow-flood-context.R")
streamflow_flood_build<-build_flood_context_viewer(
  network=getOption("swc.flood.network","data/diagnostics/streamflow-network-pilot/viewer"))
message("Flood-context pilot built locally. Staging, production and automatic updates are unchanged.")
