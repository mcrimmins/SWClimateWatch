source("R/conditions-synopsis-impacts-pilot.R")
synopsis_impacts_validation <- validate_synopsis_impacts_pilot(
  getOption("swc.synopsis.impacts.output","data/diagnostics/synopsis-impacts-pilot"))
