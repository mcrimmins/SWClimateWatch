# Read-only UI overlay of existing local Explorer caches. No rendering or downloads.
source("R/wildfire-explorer.R")
source("scripts/load-daily-explorer-connected.R")
sources_file<-file.path(connected_explorer_root(),"sources.rds")
if(!file.exists(sources_file))stop("Build the connected Explorer cached local review first.")
sources<-readRDS(sources_file)
for(f in c(file.path(wildfire_explorer_root(),"wildfire/index.html"),file.path(streamflow_explorer_root(),"streamflow-panel.html")))if(!file.exists(f))stop("Missing cached Explorer review: ",f)
assets<-c("scripts/wildfire-assets/wildfire.css","scripts/wildfire-assets/wildfire-shared.js","scripts/wildfire-assets/explorer-context.js",
 "scripts/nws-hazards-assets/hazards.css","scripts/nws-hazards-assets/hazards.js","scripts/nws-hazards-assets/hazards-explorer.js")
frame_sizing_response<-function(req){
 name<-sub('[.]swc-[a-f0-9]{16}([.](js|css))$','\\1',basename(req$PATH_INFO))
 match<-which(basename(assets)==name)
 if(length(match)==1L&&req$REQUEST_METHOD%in%c("GET","HEAD")){
  file<-assets[[match]];type<-if(endsWith(file,".js"))"application/javascript"else"text/css"
  return(list(status=200L,headers=list("Content-Type"=paste0(type,"; charset=utf-8"),"Cache-Control"="no-store"),body=if(req$REQUEST_METHOD=="HEAD")raw()else readBin(file,"raw",n=file.info(file)$size)))
 }
 wildfire_explorer_response(req,sources=sources)
}
if(exists("frame_sizing_server")&&inherits(frame_sizing_server,"WebServer"))httpuv::stopServer(frame_sizing_server)
frame_sizing_server<-httpuv::startServer("127.0.0.1",8813L,list(call=frame_sizing_response))
if(interactive())utils::browseURL("http://127.0.0.1:8813/")
message("Frame-sizing UI review: http://127.0.0.1:8813/; existing cached data only. Stop with httpuv::stopServer(frame_sizing_server).")
