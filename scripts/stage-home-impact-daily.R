source("R/home-impact-daily.R")
args<-commandArgs(trailingOnly=TRUE)
if(length(args)!=1L)stop("Supply the publication destination.")
stage_home_impact_daily(args[[1L]])
