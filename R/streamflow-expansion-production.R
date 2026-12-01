source("R/streamflow-production-release.R")
source("R/streamflow-expansion-daily.R")

# Import inputs for the expansion without rolling back production's existing
# observations, dated releases, publication statuses or archive content.
prime_streamflow_expansion_inputs <- function(seed, project=".") {
  ids<-expansion_review()$id
  paths<-vapply(seed$manifest$files,`[[`,character(1),"path")
  state_root<-"data/diagnostics/streamflow-network-pilot/state"
  required<-unlist(lapply(ids,function(id)paste0(state_root,"/",id,c(".rds",".rds.sha256"))),use.names=FALSE)
  if(!all(required%in%paths))stop("Seed lacks the ten verified expansion states.")
  backup<-file.path(project,"data/diagnostics/streamflow-production-transfer/expansion-backups",format(Sys.time(),"%Y%m%dT%H%M%S"))
  copied<-0L
  for(p in paths[startsWith(paths,"data/raw/")]) {
    if(!streamflow_production_seed_safe(p))stop("Unexpected raw seed path.")
    target<-file.path(project,p)
    if(!file.exists(target)) {small_flow_copy(file.path(seed$directory,p),target);copied<-copied+1L}
  }
  rows<-lapply(ids,function(id){
    p<-file.path(state_root,paste0(id,".rds"))
    data.frame(id=id,status=expansion_seed_state(file.path(seed$directory,p),file.path(project,p),id,backup))
  })
  print(do.call(rbind,rows),row.names=FALSE)
  message("Primed ",copied," missing public cache files. Existing 32-gauge states and all production releases/statuses retained.")
  invisible(do.call(rbind,rows))
}
prime_streamflow_expansion_production <- function(bundle) {
  streamflow_production_guard()
  if(Sys.getenv("SWC_STREAMFLOW_NETWORK")!="expanded42")stop("Enable expanded42 before verifying the seed.")
  seed<-verify_streamflow_production_seed(bundle)
  on.exit(unlink(seed$directory,recursive=TRUE),add=TRUE)
  if(!identical(streamflow_release_commit(),seed$manifest$source_commit))stop("Production and seed commits differ.")
  prime_streamflow_expansion_inputs(seed)
}
