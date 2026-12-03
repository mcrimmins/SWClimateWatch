# Offline synthetic/mocked checks only. No rebuild, render, notification or S3.
local({
  old<-Sys.getenv(c("SWC_TIMING_PATH","SWC_TIMING_ENABLED","SWC_TIMING_RUN_ID","SWC_TIMING_PARENT_SPAN"),unset=NA_character_)
  on.exit(for(name in names(old))if(is.na(old[[name]]))Sys.unsetenv(name)else do.call(Sys.setenv,stats::setNames(list(old[[name]]),name)))
  root<-normalizePath(".",winslash="/",mustWork=TRUE)
  out<-file.path(root,"data/diagnostics/update-cycle-timing/local-tests")
  dir.create(out,recursive=TRUE,showWarnings=FALSE)
  Sys.setenv(SWC_TIMING_ENABLED="true",SWC_TIMING_PATH=file.path(out,"events.csv"))
  Sys.unsetenv(c("SWC_TIMING_RUN_ID","SWC_TIMING_PARENT_SPAN"))
  result<-testthat::test_dir("tests/testthat",filter="^(workflow-timing|update-enabled-prism-maps|deploy-site-s3|daily-update|daily-publish|streamflow42-production)$",reporter="summary",stop_on_failure=TRUE)
  message("PASS: offline workflow timing, map plans, daily orchestration and publication safeguards. No live commands or requests.")
})
