source("R/streamflow-small-watershed.R")
small_flow_assessment <- assess_small_flow(
 cutoff=getOption("swc.small.flow.cutoff",Sys.Date()-1L),
 download=!identical(getOption("swc.streamflow.download",TRUE),FALSE),
 noaa=!identical(getOption("swc.small.flow.noaa",TRUE),FALSE))
