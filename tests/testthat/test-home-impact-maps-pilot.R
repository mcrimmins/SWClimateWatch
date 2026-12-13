source(testthat::test_path("..","..","R","home-impact-maps-pilot.R"))
source(testthat::test_path("..","..","tests","testthat","test-conditions-synopsis-impacts-pilot.R"))

testthat::test_that("Home map selection respects half-open dates, deduplication and partial coverage", {
  x<-impact_test_cache();x$report_days[["2026-09-07"]]$reports[[1]]$lat<-32
  x$report_days[["2026-09-07"]]$reports[[1]]$lon<- -110
  c<-home_impacts_case(x,"2026-09-08","Fixture")
  testthat::expect_equal(c$reports$count,1L)
  testthat::expect_null(names(c$reports$rows))
  testthat::expect_null(names(c$fires$rows))
  json<-jsonlite::toJSON(c,auto_unbox=TRUE,null="null")
  testthat::expect_match(as.character(json),'"rows":[{',fixed=TRUE)
  testthat::expect_equal(c$reports$unmapped,0L)
  testthat::expect_equal(c$fires$count,1L)
  testthat::expect_equal(c$fires$unmapped,1L)
  testthat::expect_true(c$reports$complete)
  testthat::expect_match(c$reports$rows[[1]]$source_record,"https://mesonet",fixed=TRUE)
  x$fire_cases[[1]]$incidents[[1]]$discovered<-"2026-09-08T12:00:00Z"
  testthat::expect_equal(home_impacts_case(x,"2026-09-08","Boundary")$fires$count,0L)
  p<-home_impacts_case(x,"2026-09-08","Partial",TRUE)
  testthat::expect_false(p$reports$complete)
  testthat::expect_equal(p$reports$available_days,7L)
  testthat::expect_true(home_impacts_case(x,"2026-09-08","Original")$reports$complete)
  x$report_days[["2026-09-07"]]$reports<-list()
  testthat::expect_equal(home_impacts_case(x,"2026-09-08","Empty")$reports$count,0L)
  x$fire$cases<-list()
  testthat::expect_false(home_impacts_case(x,"2026-09-08","Unavailable")$fires$complete)
})
testthat::test_that("embedded records cannot close the data script", {
  html<-home_impacts_html(list(cases=list(list(label="</script><img src=x onerror=alert(1)>"))))
  testthat::expect_false(grepl('</script><img',html,fixed=TRUE))
  testthat::expect_match(html,'\\u003c',fixed=TRUE)
})
