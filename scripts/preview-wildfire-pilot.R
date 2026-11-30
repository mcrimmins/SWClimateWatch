source("R/wildfire-pilot.R")
directory<-file.path(wildfire_root(),"viewer")
validate_wildfire_pilot(directory)
url<-"http://127.0.0.1:8809/"
response<-tryCatch(httr2::request(paste0(url,"wildfire-data.json"))|>httr2::req_timeout(2)|>httr2::req_perform(),error=function(e)NULL)
if(!is.null(response)){
  if(!identical(httr2::resp_body_json(response)$pilot,"swc-wildfire"))stop("Port 8809 belongs to another preview. Stop that server before starting this preview.")
}else wildfire_server<-servr::httd(directory,host="127.0.0.1",port=8809L,browser=FALSE,daemon=TRUE)
if(interactive())utils::browseURL(url)
message("Local AZ/NM wildfire pilot: ",url)
