source("R/streamflow-small-watershed.R")
p<-small_flow_paths();plan<-read.csv(file.path(p$root,"benchmark-plan.csv"),stringsAsFactors=FALSE)
saved<-read.csv(file.path(p$root,"assessment-summary.csv"),stringsAsFactors=FALSE)$cutoff
sites<-plan[,names(streamflow_network_sites()),drop=FALSE]
small_flow_replay<-small_flow_run(sites,"expanded",as.Date(getOption("swc.small.flow.cutoff",saved)),"cache_replay",FALSE)
build_small_flow_viewer(small_flow_replay$viewer)
message("Offline replay only; this is not evidence of live incremental runtime.")
