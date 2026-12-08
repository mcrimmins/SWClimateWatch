# Run from the project root. Cached local inputs only.
source("R/conditions-synopsis-impacts-pilot.R")
synopsis_impacts_pilot <- build_synopsis_impacts_pilot(
  sources=getOption("swc.synopsis.impacts.sources",impact_synopsis_sources()),
  cases=getOption("swc.synopsis.impacts.cases",NULL),
  output_dir=getOption("swc.synopsis.impacts.output","data/diagnostics/synopsis-impacts-pilot"))
