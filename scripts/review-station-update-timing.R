# Read timing CSV only. Nothing is recalculated or staged.
station_timing_review<-local({
  path<-getOption("swc.station.timing.path",Sys.getenv("SWC_TIMING_PATH","data/diagnostics/update-cycle-timing/events.csv"))
  if(!file.exists(path))stop("Choose a station timing CSV with options(swc.station.timing.path=...).")
  x<-read.csv(path,stringsAsFactors=FALSE)
  run<-getOption("swc.station.timing.run",tail(x$run_id,1))
  x<-x[x$run_id==run,,drop=FALSE]
  ends<-x[x$event=="END",,drop=FALSE]
  starts<-x[x$event=="START",,drop=FALSE]
  station<-startsWith(ends$stage,"station.")|ends$stage=="Station update"
  if(!any(station))stop("No station spans in selected run.")
  children<-tapply(ends$elapsed_seconds,ends$parent_span_id,sum)
  child_seconds<-unname(children[ends$span_id]);child_seconds[is.na(child_seconds)]<-0
  ends$exclusive_seconds<-round(ends$elapsed_seconds-child_seconds,3)
  if(any(ends$exclusive_seconds< -0.05))stop("Overlapping child timings require separate review; cannot sum categories safely.")
  ends$exclusive_seconds<-pmax(0,ends$exclusive_seconds)
  spans<-ends[station,,drop=FALSE]
  categories<-aggregate(exclusive_seconds~category,data=spans,FUN=sum)
  categories<-categories[order(categories$exclusive_seconds,decreasing=TRUE),]
  by_uid<-spans[grepl("^station[.]uid[.][0-9]+[.]",spans$stage),,drop=FALSE]
  stations<-data.frame(uid=character(),exclusive_seconds=numeric())
  if(nrow(by_uid)){
    by_uid$uid<-sub("^station[.]uid[.]([0-9]+)[.].*$","\\1",by_uid$stage)
    stations<-aggregate(exclusive_seconds~uid,data=by_uid,FUN=sum)
    stations<-stations[order(stations$exclusive_seconds,decreasing=TRUE),]
  }
  incomplete<-starts[!starts$span_id%in%ends$span_id,,drop=FALSE]
  message("Run: ",run,"; timings are observations, not a performance saving.")
  message("Station categories excluding nested child time:");print(categories,row.names=FALSE)
  message("Slowest station UIDs (exclusive measured work):");print(head(stations,15),row.names=FALSE)
  if(nrow(incomplete))message("Incomplete spans present: ",nrow(incomplete),"; totals are partial.")
  invisible(list(run_id=run,categories=categories,stations=stations,spans=spans,incomplete=incomplete))
})
