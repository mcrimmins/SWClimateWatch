source("R/wildfire-daily.R")
source("scripts/load-daily-explorer-connected.R")
args<-commandArgs(trailingOnly=TRUE)
run_date<-if(length(args))as.Date(args[[1]])else Sys.Date()
wildfire_daily_guard()
s<-read.csv(file.path(wildfire_daily_root(),"workflow-status.csv"),stringsAsFactors=FALSE)
print(s,row.names=FALSE)
if(nrow(s)!=1L||s$status!="READY"||s$mode!="live"||s$run_date!=as.character(run_date)||s$requests>12L||s$retry_pending!=0L)stop("A completed READY wildfire refresh for this run date within the 12-request budget is required.")
for(directory in c("site/daily-explorer","site/_site/daily-explorer")){
 source("R/daily-explorer-connected-staging.R",local=TRUE)
 validate_connected_static(directory);w<-validate_wildfire_connected(directory)
 if(!identical(w$run_date,s$run_date)||!identical(w$cutoff,s$cutoff))stop("Source/rendered wildfire release differs from the completed daily refresh.")
 for(y in c(2025L,2026L)){
  expected<-file.path(paste0("data/diagnostics/daily-explorer-wy",y,"-release"),paste0("wy",y,"-release.json"))
  actual<-file.path(directory,"archive",paste0("wy",y),basename(expected))
  if(!identical(wildfire_hash(expected),wildfire_hash(actual)))stop("Accepted archive marker differs: ",y)
 }
}
if(!identical(wildfire_hash("site/daily-explorer/connected/connected-release.json"),wildfire_hash("site/_site/daily-explorer/connected/connected-release.json")))stop("Source/rendered connected seals differ.")
if(s$seconds>180)warning("Wildfire refresh exceeded the initial 180-second review target; assess timing before promotion.")
message("PASS: dated daily wildfire refresh, source/rendered standard Explorer, reviewed timeline and both retained archive years.")
