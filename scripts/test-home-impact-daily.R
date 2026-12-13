withr::with_envvar(c(SWC_HOME_IMPACTS="false"),{
  source("scripts/test-synopsis-impacts-daily.R")
  source("scripts/test-home-impact-static-pilot.R")
  testthat::test_file("tests/testthat/test-home-impact-daily.R",stop_on_failure=TRUE)
  project_root<-normalizePath(".",winslash="/",mustWork=TRUE)
  testthat::test_file("tests/testthat/test-deploy-site-s3.R",stop_on_failure=TRUE)
})
