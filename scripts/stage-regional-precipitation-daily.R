source("R/regional-precipitation-daily.R")
args<-commandArgs(trailingOnly=TRUE)
if(length(args)!=1L)stop("Supply the publication destination.")
stage_regional_precipitation_daily(args[1L])
