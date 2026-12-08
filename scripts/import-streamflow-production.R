args<-commandArgs(trailingOnly=TRUE)
if(length(args)!=1L)stop("Provide the accepted staging production seed path.")
source("R/streamflow-production-release.R")
import_streamflow_production_seed(args[[1]])
