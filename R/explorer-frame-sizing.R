# Verify the UI assets actually staged/rendered, not just repository sources.
check_explorer_frame_assets <- function(output_dir="site/_site",source_dir="site/daily-explorer") {
 assets<-c("scripts/wildfire-assets/wildfire.css"="connected/wildfire/wildfire.css",
  "scripts/wildfire-assets/wildfire-shared.js"="connected/wildfire/wildfire-shared.js",
  "scripts/wildfire-assets/explorer-context.js"="connected/explorer-context.js",
  "scripts/nws-hazards-assets/hazards.css"="hazards/hazards.css",
  "scripts/nws-hazards-assets/hazards.js"="hazards/hazards.js",
  "scripts/nws-hazards-assets/hazards-explorer.js"="connected/timeline-ui/hazards-explorer.js")
 for(directory in c(source_dir,file.path(output_dir,"daily-explorer"))){
  for(from in names(assets)){
   target<-file.path(directory,assets[[from]])
   if(!file.exists(target)||!identical(unname(tools::md5sum(from)),unname(tools::md5sum(target))))stop("Missing or stale event-frame sizing asset: ",target)
  }
  source("R/site-cache.R",local=TRUE);swc_cache_validate_app(file.path(directory,"hazards"))
  message("PASS: all six current event-frame sizing assets match: ",directory)
 }
 invisible(TRUE)
}
