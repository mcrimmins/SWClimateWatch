source("R/streamflow-flood-context.R")
validate_flood_context_viewer()
directory<-file.path(flood_context_root(),"viewer");url<-"http://127.0.0.1:8812/"
response<-tryCatch(httr2::request(paste0(url,"flood-context.json"))|>httr2::req_timeout(2)|>httr2::req_perform(),error=function(e)NULL)
if(!is.null(response)) {
  if(!identical(httr2::resp_body_json(response)$pilot,"swc-flood-context"))stop("Port 8812 belongs to another preview.")
}else streamflow_flood_server<-servr::httd(directory,host="127.0.0.1",port=8812L,browser=FALSE,daemon=TRUE)
if(interactive())utils::browseURL(url)
message("Local Streamflow and flood context: ",url)
