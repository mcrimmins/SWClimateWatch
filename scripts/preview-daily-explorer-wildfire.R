source("R/wildfire-explorer.R")
url<-"http://127.0.0.1:8810/"
response<-tryCatch(httr2::request(paste0(url,"release.json"))|>httr2::req_timeout(2)|>httr2::req_perform(),error=function(e)NULL)
if(!is.null(response)){
  if(!isTRUE(httr2::resp_body_json(response)$local_wildfire_explorer))stop("Port 8810 belongs to another preview.")
}else wildfire_explorer_server<-serve_wildfire_explorer()
if(interactive())utils::browseURL(url)
message("Local integrated Explorer: ",url)
