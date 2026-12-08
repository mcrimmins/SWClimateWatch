source("R/wildfire-staging.R")
build_wildfire_trial(download=!identical(getOption("swc.wildfire.download",TRUE),FALSE))
