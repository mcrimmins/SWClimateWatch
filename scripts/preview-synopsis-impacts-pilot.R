source("scripts/validate-synopsis-impacts-pilot.R")
directory<-normalizePath(getOption("swc.synopsis.impacts.output","data/diagnostics/synopsis-impacts-pilot"),winslash="/",mustWork=TRUE)
# Static HTML needs no server, JavaScript, map copies or network requests.
url<-paste0("file:///",utils::URLencode(file.path(directory,"index.html")))
if(interactive())utils::browseURL(url)
message("Local synopsis evidence review: ",url)
