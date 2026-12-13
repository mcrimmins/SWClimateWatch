source("R/home-impact-maps-pilot.R")
home_impact_maps_pilot<-build_home_impact_maps_pilot(
  sources=getOption("swc.home.impacts.sources",impact_synopsis_sources()),
  output_dir=getOption("swc.home.impacts.output","data/diagnostics/home-impact-maps-pilot"))
