source("R/wildfire-pilot.R")
wildfire_pilot <- build_wildfire_pilot(
  download=!identical(getOption("swc.wildfire.download",TRUE),FALSE),
  refresh=isTRUE(getOption("swc.wildfire.refresh",FALSE)))
