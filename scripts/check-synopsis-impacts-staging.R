source("R/conditions-synopsis-impacts-staging.R")
synopsis_stage_guard()
root<-"data/diagnostics/synopsis-impacts-staging"
directory<-readLines(file.path(root,"current-release.txt"),n=1L)
manifest<-validate_synopsis_staging_viewer(directory)
head<-trimws(system2("git",c("rev-parse","HEAD"),stdout=TRUE))
if(manifest$commit!=head)stop("Trial commit differs from current checkout.")
cat("PASS: portable synopsis highlights/history release matches staging checkout. No source refresh or publication.\n")
