source("R/home-impact-daily.R")
if(!home_daily_enabled())stop("SWC_HOME_IMPACTS must be true for the publication check.")
destination<-Sys.getenv("SWC_S3_DESTINATION");synopsis_daily_guard(destination)
m<-validate_home_impact_daily("site/_site",destination)
p<-home_daily_paths(destination);saved<-readRDS(p$success)
args<-commandArgs(trailingOnly=TRUE);date<-if(length(args))args[[1L]]else as.character(Sys.Date())
if(m$status!="READY"||!identical(saved$publication_date,date)||saved$relative!=m$relative||saved$requests!=0L)
  stop("A complete READY and successfully published 30-day Home summary for this publication date is required.")
print(data.frame(status="PUBLISHED",publication_date=saved$publication_date,cutoff=saved$date,days=saved$days,
  reports=saved$case$reports$count,wildfire_discoveries=saved$case$fires$count,requests=saved$requests,reused=saved$reused,
  seconds=saved$seconds,published_utc=saved$published_utc),row.names=FALSE)
cat("PASS: Home thumbnail, full PNG, current 30-day counts, matching cutoff and source/rendered assets verified.\n")
