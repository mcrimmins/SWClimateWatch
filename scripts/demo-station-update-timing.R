# Real summary/reference functions on tiny synthetic observations only.
# No ACIS request, operational cache, actual page publication or map render.
station_timing_demo_path<-local({
  source("R/daily-publish.R")
  context<-swc_daily_publish_station_context()
  previous<-Sys.getenv(c("SWC_TIMING_PATH","SWC_TIMING_ENABLED","SWC_TIMING_RUN_ID","SWC_TIMING_PARENT_SPAN"),unset=NA_character_)
  on.exit(for(name in names(previous))swc_timing_restore(previous[[name]],name))
  directory<-file.path("data/diagnostics/station-update-timing",swc_timing_id("synthetic-demo"))
  dir.create(directory,recursive=TRUE);directory<-normalizePath(directory,winslash="/",mustWork=TRUE)
  path<-file.path(directory,"events.csv")
  Sys.setenv(SWC_TIMING_ENABLED="true",SWC_TIMING_PATH=path,SWC_TIMING_RUN_ID=swc_timing_id("station-demo"))
  Sys.unsetenv("SWC_TIMING_PARENT_SPAN")
  dates<-seq(as.Date("2020-01-01"),as.Date("2020-01-10"),by="day")
  daily<-do.call(rbind,lapply(c("maxt","mint","pcpn"),function(v)data.frame(date=dates,variable=v,
    numeric_value=switch(v,maxt=70,mint=50,pcpn=0.1),observed=TRUE,flag="",source="DEMO",trace=FALSE,accumulated=FALSE)))
  stations<-data.frame(uid=1:2,sid=c("demo1","demo2"),name=c("Demo A","Demo B"),state="AZ",role="fixed",longitude=-111,latitude=34)
  caches<-list(list(uid=1L,as_of=max(dates),daily=daily),NULL)
  swc_timing_run("station.synthetic_demo","station-total",{
    context$acis_station_explorer_rows(stations,max(dates),caches=caches,periods="7day")
    context$write_acis_station_explorer_details(stations,caches,max(dates),output_dir=file.path(directory,"details"),
      reference_cache_dir=file.path(directory,"normals"),monthly_cache_dir=file.path(directory,"monthly"))
  })
  message("SYNTHETIC DEMO ONLY; timings are not production benchmarks: ",path)
  path
})
