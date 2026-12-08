# Observational timing only. Never serialize arguments, data, errors or credentials.
swc_timing_enabled <- function() !tolower(Sys.getenv("SWC_TIMING_ENABLED","true")) %in% c("false","0","off","no")
swc_timing_id <- function(prefix) paste(prefix,format(Sys.time(),"%Y%m%dT%H%M%OS6",tz="UTC"),Sys.getpid(),basename(tempfile("span")),sep="-")
swc_timing_context <- function(scope) {
  previous<-Sys.getenv("SWC_TIMING_RUN_ID",unset=NA_character_)
  if(is.na(previous)||!nzchar(previous))Sys.setenv(SWC_TIMING_RUN_ID=swc_timing_id(scope))
  previous
}
swc_timing_restore <- function(previous,name="SWC_TIMING_RUN_ID") {
  if(is.na(previous))Sys.unsetenv(name)else do.call(Sys.setenv,stats::setNames(list(previous),name))
  invisible(NULL)
}
swc_timing_write <- function(row) {
  path<-Sys.getenv("SWC_TIMING_PATH","data/diagnostics/update-cycle-timing/events.csv")
  tryCatch({
    dir.create(dirname(path),recursive=TRUE,showWarnings=FALSE)
    append<-file.exists(path)&&file.info(path)$size>0
    if(append) {
      header<-names(utils::read.csv(path,nrows=0,check.names=FALSE))
      if(!identical(header,names(row)))stop("Timing CSV schema differs; choose a new timing path.")
    }
    utils::write.table(row,path,sep=",",row.names=FALSE,col.names=!append,append=append,qmethod="double")
  },error=function(e)message("Timing report could not be written; workflow behavior is unchanged."))
  invisible(NULL)
}
swc_timing_run <- function(stage,category,expr) {
  if(!swc_timing_enabled())return(expr)
  previous_run<-swc_timing_context("standalone")
  previous_parent<-Sys.getenv("SWC_TIMING_PARENT_SPAN",unset=NA_character_)
  span<-swc_timing_id("stage");run<-Sys.getenv("SWC_TIMING_RUN_ID")
  started<-Sys.time();clock<-proc.time()[["elapsed"]];status<-"INTERRUPTED"
  emit<-function(event,status,elapsed=NA_real_)swc_timing_write(data.frame(
    schema_version=1L,run_id=run,span_id=span,
    parent_span_id=if(is.na(previous_parent))""else previous_parent,
    pid=Sys.getpid(),stage=stage,category=category,event=event,status=status,
    started_utc=format(started,"%Y-%m-%dT%H:%M:%OS3Z",tz="UTC"),
    recorded_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%OS3Z",tz="UTC"),
    elapsed_seconds=round(elapsed,3),stringsAsFactors=FALSE))
  on.exit({
    elapsed<-proc.time()[["elapsed"]]-clock
    swc_timing_restore(previous_parent,"SWC_TIMING_PARENT_SPAN")
    emit("END",status,elapsed)
    message("Timing stage `",stage,"` ",status," in ",sprintf("%.3fs",elapsed),".")
    swc_timing_restore(previous_run)
  },add=TRUE)
  emit("START","RUNNING")
  message("Timing stage `",stage,"` START [",category,"].")
  Sys.setenv(SWC_TIMING_PARENT_SPAN=span)
  result<-withCallingHandlers(withVisible(force(expr)),error=function(e)status<<-"FAILED")
  status<-"COMPLETE"
  if(result$visible)result$value else invisible(result$value)
}
