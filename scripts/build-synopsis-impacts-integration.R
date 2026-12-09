source("R/conditions-synopsis-impacts-integration.R",encoding="UTF-8")
synopsis_impacts_integration<-build_synopsis_impacts_integration(
  pilot_dir=getOption("swc.synopsis.integration.pilot","data/diagnostics/synopsis-impacts-pilot"),
  output_dir=getOption("swc.synopsis.integration.output","data/diagnostics/synopsis-impacts-integration"),
  include_latest=getOption("swc.synopsis.integration.latest",TRUE),
  history_days=getOption("swc.synopsis.integration.history.days",7L))
