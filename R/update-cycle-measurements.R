# Validate measurement completeness, not climate data. Existing publication
# validators remain authoritative for the site and its source releases.
check_update_cycle_measurements <- function(path,expected_run_id=NULL,write_reports=TRUE) {
  rows<-utils::read.csv(path,stringsAsFactors=FALSE)
  required<-c("run_id","span_id","parent_span_id","pid","stage","category","event","status","elapsed_seconds")
  if(!nrow(rows)||!all(required%in%names(rows)))stop("Timing report is empty or lacks required fields.")
  if(is.null(expected_run_id)||!nzchar(expected_run_id))expected_run_id<-tail(rows$run_id,1)
  rows<-rows[rows$run_id==expected_run_id,,drop=FALSE]
  if(!nrow(rows))stop("Expected measured run is absent from the timing report.")
  rows$parent_span_id[is.na(rows$parent_span_id)]<-""
  starts<-rows[rows$event=="START",,drop=FALSE];ends<-rows[rows$event=="END",,drop=FALSE]
  if(any(!rows$event%in%c("START","END"))||anyDuplicated(starts$span_id)||anyDuplicated(ends$span_id)||
     !setequal(starts$span_id,ends$span_id))stop("Timing spans are duplicated or incomplete; retain the report for diagnosis.")
  if(any(starts$status!="RUNNING")||any(!ends$status%in%c("COMPLETE","FAILED","INTERRUPTED")))stop("Invalid timing event status.")
  matched<-match(starts$span_id,ends$span_id)
  for(field in c("stage","category","pid","parent_span_id"))
    if(!identical(starts[[field]],ends[[field]][matched]))stop("Timing span identity differs between start and end.")
  if(any(!is.finite(ends$elapsed_seconds)|ends$elapsed_seconds<0))stop("Invalid elapsed timing values.")
  if(any(nzchar(starts$parent_span_id)&!starts$parent_span_id%in%starts$span_id))stop("Timing parent span is missing.")
  required_stages<-c("Render Quarto site","Validate rendered maps and pages","Upload stable map links",
    "Upload site to S3","Upload pages, application assets and data with revalidation","Site publication")
  for(stage in required_stages)if(!any(ends$stage==stage&ends$status=="COMPLETE"))stop("Missing completed measured stage: ",stage)
  if(!any(ends$category=="cached-staging"&ends$status=="COMPLETE"))stop("Cached staging measurements are missing.")
  totals<-grepl("-total$",ends$category)
  columns<-c("run_id","span_id","parent_span_id","pid","category","stage","status","elapsed_seconds")
  stages<-ends[!totals,columns,drop=FALSE]
  stages<-stages[order(stages$elapsed_seconds,decreasing=TRUE),,drop=FALSE]
  summary<-data.frame(status="PASS",run_id=expected_run_id,spans=nrow(ends),
    map_families=sum(ends$category=="map-family"),failed_spans=sum(ends$status=="FAILED"),
    publication_seconds=ends$elapsed_seconds[ends$stage=="Site publication"&ends$status=="COMPLETE"][1],stringsAsFactors=FALSE)
  if(write_reports){
    directory<-dirname(path)
    utils::write.csv(stages,file.path(directory,"stages.csv"),row.names=FALSE)
    utils::write.csv(ends[totals,columns,drop=FALSE],file.path(directory,"totals.csv"),row.names=FALSE)
    utils::write.csv(summary,file.path(directory,"measurement-summary.csv"),row.names=FALSE)
  }
  print(summary,row.names=FALSE)
  if(!summary$map_families)message("Map generation was skipped by the existing cache policy; no family runtime can be inferred from this run.")
  message("PASS: complete staging/render/validation/upload measurement spans. Nested timings overlap; do not sum all rows.")
  invisible(list(summary=summary,stages=stages,totals=ends[totals,,drop=FALSE]))
}
