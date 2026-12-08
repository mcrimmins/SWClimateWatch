source("R/streamflow-small-watershed.R")
saved<-read.csv(file.path(small_flow_root(),"assessment-summary.csv"),stringsAsFactors=FALSE)$cutoff
small_flow_benchmark <- benchmark_small_flow(
 cutoff=as.Date(getOption("swc.small.flow.cutoff",saved)),
 trials=getOption("swc.small.flow.trials",3L),
 download=!identical(getOption("swc.streamflow.download",TRUE),FALSE))
