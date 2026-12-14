source("R/regional-precipitation-daily.R")
if(!regional_daily_enabled())stop("SWC_REGIONAL_PRECIPITATION must be true for this publication check.")
destination<-Sys.getenv("SWC_S3_DESTINATION");synopsis_daily_guard(destination)
m<-validate_regional_precipitation_daily("site/_site",destination)
saved<-readRDS(regional_daily_paths(destination)$success)
args<-commandArgs(trailingOnly=TRUE);date<-if(length(args))args[1L]else as.character(Sys.Date())
if(m$status!="READY"||!identical(saved$publication_date,date)||saved$relative!=m$relative||saved$requests!=0L)
  stop("A complete READY and successfully published regional precipitation release for this date is required.")
print(data.frame(status="PUBLISHED",publication_date=saved$publication_date,cutoff=saved$date,regions=3L,seasons=3L,
  requests=saved$requests,reused=saved$reused,files_built=saved$files_built,files_reused=saved$files_reused,
  seconds=saved$seconds,published_utc=saved$published_utc),row.names=FALSE)
cat("PASS: regional Home charts, current climate cutoff, reference support, source/rendered assets and successful publication verified.\n")
