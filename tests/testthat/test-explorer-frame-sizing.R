frame_project<-normalizePath(testthat::test_path("../.."),winslash="/",mustWork=TRUE)
withr::local_dir(frame_project)
source("R/explorer-frame-sizing.R")
source("R/site-cache.R")
testthat::test_that("publication rejects stale canonical and versioned frame assets",{
 root<-tempfile();dir.create(root);withr::defer(unlink(root,recursive=TRUE))
 src<-file.path(root,"source");out<-file.path(root,"rendered")
 assets<-c("scripts/wildfire-assets/wildfire.css"="connected/wildfire/wildfire.css","scripts/wildfire-assets/wildfire-shared.js"="connected/wildfire/wildfire-shared.js","scripts/wildfire-assets/explorer-context.js"="connected/explorer-context.js","scripts/nws-hazards-assets/hazards.css"="hazards/hazards.css","scripts/nws-hazards-assets/hazards.js"="hazards/hazards.js","scripts/nws-hazards-assets/hazards-explorer.js"="connected/timeline-ui/hazards-explorer.js")
 for(directory in c(src,file.path(out,"daily-explorer"))){
  for(from in names(assets)){target<-file.path(directory,assets[[from]]);dir.create(dirname(target),recursive=TRUE,showWarnings=FALSE);file.copy(from,target)}
  hazards<-file.path(directory,"hazards");writeLines('<html><head><link href="hazards.css"><script src="hazards.js"></script></head></html>',file.path(hazards,"index.html"));swc_cache_version_app(hazards)
 }
 testthat::expect_true(check_explorer_frame_assets(out,src))
 target<-file.path(out,"daily-explorer/connected/wildfire/wildfire-shared.js");writeLines("outdated",target)
 testthat::expect_error(check_explorer_frame_assets(out,src),"stale event-frame")
 file.copy("scripts/wildfire-assets/wildfire-shared.js",target,overwrite=TRUE)
 hazards<-file.path(out,"daily-explorer/hazards");manifest<-jsonlite::read_json(file.path(hazards,"cache-assets.json"),simplifyVector=TRUE)
 versioned<-manifest$assets$file[manifest$assets$canonical=="hazards.js"];writeLines("outdated",file.path(hazards,versioned))
 testthat::expect_error(check_explorer_frame_assets(out,src),"stale or unlinked versioned")
})
