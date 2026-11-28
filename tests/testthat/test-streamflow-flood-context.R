flood_project<-normalizePath(testthat::test_path("../.."),winslash="/",mustWork=TRUE)
source(file.path(flood_project,"R/streamflow-flood-context.R"))
flood_fixture<-function(){
  list(g=list(id="USGS-09498500",name="Salt River",state="AZ",lat=33.62,lon=-110.92),
    response=list(status=200L,fetched_utc="2026-11-28T12:00:00Z",stale=FALSE,note="",data=list(
      usgsId="09498500",lid="SLRA3",state=list(abbreviation="AZ"),latitude=33.62,longitude=-110.92,name="Salt River near Roosevelt",
      inService=list(enabled=TRUE),flood=list(stageUnits="ft",flowUnits="cfs",
        categories=list(action=list(stage=0,flow=-9999),minor=list(stage=5,flow=100),moderate=list(stage=8,flow=200),major=list(stage=10,flow=300)),
        impacts=list(list(stage=5,statement="Potential lowland flooding."))),
      status=list(observed=list(primary=4,primaryUnit="ft",secondary=.05,secondaryUnit="kcfs",floodCategory="no_flooding",validTime="2026-11-28T11:00:00Z"),
        forecast=list(primary=100,primaryUnit="ft",floodCategory="major")))))
}
testthat::test_that("NWPS numbers preserve real zero and negative stage but exclude missing sentinels",{
  for(x in list(NULL,"4",-999,-9999,Inf,NA_real_))testthat::expect_true(is.na(flood_context_number(x)))
  testthat::expect_equal(flood_context_number(0),0)
  testthat::expect_equal(flood_context_number(-1.2),-1.2)
  testthat::expect_true(is.na(flood_context_number(-1.2,TRUE)))
  testthat::expect_equal(flood_context_flow(1.25,"kcfs"),1250)
  testthat::expect_true(is.na(flood_context_flow(12,"cms")))
})
testthat::test_that("exact matches preserve thresholds and impact text without forecasts",{
  f<-flood_fixture();g<-flood_context_parse(f$g,f$response,as.POSIXct("2026-11-28 12:00:00",tz="UTC"))
  testthat::expect_identical(g$match,"MATCHED")
  testthat::expect_equal(g$thresholds[[1]]$stage_ft,0)
  testthat::expect_true(is.na(g$thresholds[[1]]$flow_cfs))
  testthat::expect_equal(g$flow_cfs,50)
  testthat::expect_true(g$observed_usable)
  testthat::expect_equal(g$impact_count,1L)
  testthat::expect_identical(g$source_category,"no_flooding")
  testthat::expect_false(any(grepl("forecast",names(g),ignore.case=TRUE)))
})
testthat::test_that("identity and location checks withhold unsafe context",{
  f<-flood_fixture();f$response$data$usgsId<-"12345678"
  g<-flood_context_parse(f$g,f$response)
  testthat::expect_identical(g$match,"MATCH_REVIEW");testthat::expect_length(g$thresholds,0)
  f<-flood_fixture();f$response$data$latitude<-30
  testthat::expect_identical(flood_context_parse(f$g,f$response)$match,"MATCH_REVIEW")
  f<-flood_fixture();f$response$status<-404L
  testthat::expect_identical(flood_context_parse(f$g,f$response)$match,"NO_NWPS_RECORD")
})
testthat::test_that("units, ordering, stale references and future observations are guarded",{
  f<-flood_fixture();f$response$data$flood$stageUnits<-"m"
  g<-flood_context_parse(f$g,f$response)
  testthat::expect_true(all(vapply(g$thresholds,function(t)is.na(t$stage_ft),logical(1))))
  testthat::expect_true(is.na(g$impacts[[1]]$stage_ft))
  f<-flood_fixture();f$response$data$flood$categories$moderate$stage<-2
  g<-flood_context_parse(f$g,f$response)
  testthat::expect_false(g$stage_thresholds_ordered)
  testthat::expect_true(all(vapply(g$thresholds,function(t)is.na(t$stage_ft),logical(1))))
  f<-flood_fixture();f$response$stale<-TRUE
  testthat::expect_false(flood_context_parse(f$g,f$response)$observed_usable)
  f<-flood_fixture()
  testthat::expect_false(flood_context_parse(f$g,f$response,as.POSIXct("2026-11-27 12:00:00",tz="UTC"))$observed_usable)
  testthat::expect_false(flood_context_parse(f$g,f$response,as.POSIXct("2026-11-30 12:00:00",tz="UTC"))$observed_usable)
})
testthat::test_that("corrupted cached NOAA records are not reused offline",{
  d<-tempfile();dir.create(d);withr::defer(unlink(d,recursive=TRUE))
  id<-"USGS-09498500";file<-file.path(d,paste0(id,".json"));writeLines("{}",file)
  saveRDS(list(id=id,url="https://api.water.noaa.gov/nwps/v1/gauges/09498500",status=200L,fetched_time=Sys.time(),sha256="incorrect"),paste0(file,".rds"))
  metrics<-new.env();metrics$requests<-0L;metrics$bytes<-0;metrics$rows<-list();metrics$deadline<-Sys.time()+5
  testthat::expect_error(flood_context_request(id,download=FALSE,metrics=metrics,cache=d),"Verified NOAA cache missing")
  testthat::expect_equal(metrics$requests,0L)
})
