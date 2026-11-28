args<-commandArgs(trailingOnly=TRUE)
if(length(args)!=1L)stop("Provide the path to swc-streamflow-flood-seed.tar.gz.")
source("R/streamflow-flood-transfer.R")
import_flood_transfer(args[[1]],apply=TRUE)
