source("R/regional-precipitation-staging.R")
synopsis_stage_guard()
m<-validate_regional_precipitation_staging(regional_staging_release())
stopifnot(m$commit==trimws(system2("git",c("rev-parse","HEAD"),stdout=TRUE)))
