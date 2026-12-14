source("R/regional-precipitation-staging.R")
args<-commandArgs(trailingOnly=TRUE)
if(length(args)!=1L)stop("Supply the regional precipitation trial bundle.")
import_regional_precipitation_staging(args[1L])
