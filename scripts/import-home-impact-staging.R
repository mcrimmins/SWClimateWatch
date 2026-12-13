source("R/home-impact-staging.R")
args<-commandArgs(trailingOnly=TRUE)
if(length(args)!=1L)stop("Supply the transfer bundle path.")
import_home_impact_staging(args[[1L]])
