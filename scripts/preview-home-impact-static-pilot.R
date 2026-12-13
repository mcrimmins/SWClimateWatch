source("scripts/validate-home-impact-static-pilot.R")
url<-paste0("file:///",utils::URLencode(normalizePath("data/diagnostics/home-impact-static-pilot/home-preview.html",winslash="/",mustWork=TRUE)))
if(interactive())utils::browseURL(url)
message("Static impact figure review: ",url)
