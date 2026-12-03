# Offline format demonstration. Values here measure mock work, NOT site runtime.
swc_timing_demo_path<-local({
  source("R/workflow-timing.R")
  source("scripts/deploy-site-s3.R")
  previous<-Sys.getenv(c("SWC_TIMING_PATH","SWC_TIMING_ENABLED","SWC_TIMING_RUN_ID","SWC_TIMING_PARENT_SPAN"),unset=NA_character_)
  on.exit(for(name in names(previous))swc_timing_restore(previous[[name]],name))
  folder<-normalizePath("data/diagnostics",winslash="/",mustWork=TRUE)
  path<-file.path(folder,"update-cycle-timing/local-demo",paste0(swc_timing_id("demo"),".csv"))
  Sys.setenv(SWC_TIMING_PATH=path,SWC_TIMING_ENABLED="true")
  Sys.unsetenv(c("SWC_TIMING_RUN_ID","SWC_TIMING_PARENT_SPAN"))
  context<-swc_timing_context("offline-demo")
  # Every external command is replaced by this function; nothing executes.
  execute<-function(command,args,stdout,stderr)0L
  swc_timing_run("Offline demonstration","demo-total",{
    swc_timing_run("map.fixture_temperature","map-family",list(path="fixture-only"))
    swc_timing_run("map.fixture_precipitation","map-family",list(path="fixture-only"))
    for(label in c("Stage cached fixture","Render fixture","Validate fixture","Upload fixture"))
      swc_deploy_run("NEVER-EXECUTED",character(),label,.execute=execute)
  })
  message("OFFLINE DEMO ONLY: mock timings saved to ",path)
  path
})
