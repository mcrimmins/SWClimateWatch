source("R/conditions-synopsis-impacts-staging.R")
args<-commandArgs(trailingOnly=TRUE)
if(length(args)!=1L)stop("Supply the path to swc-synopsis-impacts-trial.tar.gz.")
synopsis_staging_release<-import_synopsis_staging(args[[1L]])
