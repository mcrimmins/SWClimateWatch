source("R/wildfire-explorer.R")
wildfire_explorer<-build_wildfire_explorer(download=!identical(getOption("swc.wildfire.download",TRUE),FALSE))
message("Local connected Explorer + wildfire review only. No publication or daily workflow changes.")
