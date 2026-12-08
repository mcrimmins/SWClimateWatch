source("R/streamflow-small-watershed.R")
validate_small_flow()
directory<-file.path(small_flow_root(),"viewer");url<-"http://127.0.0.1:8811/"
response<-tryCatch(httr2::request(paste0(url,"streamflow-data.json"))|>httr2::req_timeout(2)|>httr2::req_perform(),error=function(e)NULL)
if(!is.null(response)){if(!isTRUE(httr2::resp_body_json(response)$small_watershed_pilot))stop("Port 8811 belongs to another preview.")
}else small_flow_server<-servr::httd(directory,host="127.0.0.1",port=8811L,browser=FALSE,daemon=TRUE)
if(interactive())utils::browseURL(url)
message("Local smaller-watershed assessment: ",url)
