out<-getOption("swc.station.presets.output","data/diagnostics/station-summary-presets-pilot")
verified<-exists("station_summary_presets_verified")&&
  identical(station_summary_presets_verified$directory,normalizePath(out,winslash="/",mustWork=TRUE))&&
  identical(station_summary_presets_verified$seal,unname(tools::md5sum(file.path(out,"release-checksums.csv"))))
if(verified){
  inputs<-utils::read.csv(file.path(out,"input-checksums.csv"),stringsAsFactors=FALSE)
  verified<-all(file.exists(inputs$path))&&identical(unname(tools::md5sum(inputs$path)),inputs$md5)
  files<-utils::read.csv(file.path(out,"release-checksums.csv"),stringsAsFactors=FALSE)
  verified<-verified&&all(file.exists(file.path(out,files$path)))&&
    identical(unname(vapply(file.path(out,files$path),function(p)digest::digest(file=p,algo="sha256",serialize=FALSE),character(1))),files$sha256)
}
if(!verified)source("scripts/validate-station-summary-presets-pilot.R")
directory<-normalizePath(file.path(getOption("swc.station.presets.output","data/diagnostics/station-summary-presets-pilot"),"viewer"),winslash="/",mustWork=TRUE)
base<-normalizePath("data/diagnostics",winslash="/",mustWork=TRUE)
if(!startsWith(directory,paste0(base,"/")))stop("Preview must stay below data/diagnostics.")
url<-paste0("http://127.0.0.1:8786/",substring(directory,nchar(base)+2L),"/")
if(!requireNamespace("servr",quietly=TRUE))stop("Install servr to preview station details over localhost.")
response<-tryCatch(httr2::request(url)|>httr2::req_timeout(2)|>httr2::req_error(is_error=function(x)FALSE)|>httr2::req_perform(),error=function(e)NULL)
if(is.null(response))station_summary_presets_server<-servr::httd(dir=base,host="127.0.0.1",port=8786L,browser=FALSE,daemon=TRUE)else{
  if(httr2::resp_status(response)!=200L||!grepl('value="water_year"',httr2::resp_body_string(response),fixed=TRUE))stop("Port 8786 is in use by another preview.")
}
if(interactive())utils::browseURL(url)
message("Local station summary presets: ",url," . No publication.")
