source("R/station-summary-presets-pilot.R")
station_summary_presets_pilot<-build_station_summary_presets(
  getOption("swc.station.presets.output","data/diagnostics/station-summary-presets-pilot"),
  force=isTRUE(getOption("swc.station.presets.force",FALSE)))
