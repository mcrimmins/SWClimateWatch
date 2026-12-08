# Read timing evidence only; no build, validation rerun, render or publication.
swc_timing_review<-local({
  path<-getOption("swc.timing.review.path",Sys.getenv("SWC_TIMING_PATH","data/diagnostics/update-cycle-timing/events.csv"))
  if(!file.exists(path))stop("No timing CSV at ",path,". Run the offline demo or select an existing report with options(swc.timing.review.path=...).")
  all<-read.csv(path,stringsAsFactors=FALSE)
  required<-c("run_id","span_id","parent_span_id","stage","category","event","status","elapsed_seconds")
  if(!nrow(all)||!all(required%in%names(all)))stop("Invalid/empty timing report.")
  run<-getOption("swc.timing.review.run",tail(all$run_id,1))
  rows<-all[all$run_id==run,,drop=FALSE]
  ends<-rows[rows$event=="END",,drop=FALSE]
  starts<-rows[rows$event=="START",,drop=FALSE]
  pending<-starts[!starts$span_id%in%ends$span_id,,drop=FALSE]
  totals<-grepl("-total$",ends$category)
  fields<-c("category","stage","status","elapsed_seconds","parent_span_id","span_id")
  stages<-ends[!totals,fields,drop=FALSE]
  stages<-stages[order(stages$elapsed_seconds,decreasing=TRUE),,drop=FALSE]
  message("Run: ",run,"; report: ",path)
  message("Recorded stages (nested durations overlap; do not sum all rows):")
  print(stages,row.names=FALSE)
  message("Parent totals (shown separately):")
  print(ends[totals,fields,drop=FALSE],row.names=FALSE)
  if(nrow(pending)){message("Started with no matching end; incomplete/interrupted evidence:");print(pending[,c("stage","started_utc"),drop=FALSE],row.names=FALSE)}
  invisible(list(run_id=run,stages=stages,totals=ends[totals,,drop=FALSE],incomplete=pending))
})
