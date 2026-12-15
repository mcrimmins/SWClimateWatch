source(normalizePath(testthat::test_path("..","..","R","station-summary-presets-reuse.R"),winslash="/",mustWork=TRUE))
station_reuse_test_root<-normalizePath(testthat::test_path("..",".."),winslash="/",mustWork=TRUE)
reuse_fixture <- function() {
  dates<-seq(as.Date("1988-10-01"),as.Date("2026-11-03"),by="day")
  daily<-do.call(rbind,lapply(c("pcpn","maxt","mint"),function(v)data.frame(date=dates,variable=v,
    numeric_value=if(v=="pcpn")as.numeric(dates-as.Date("1980-01-01"))%%7/100 else if(v=="maxt")80 else 40,
    observed=TRUE,flag="",source="fixture",trace=FALSE,accumulated=FALSE)))
  station<-data.frame(uid=1L,sid="test",name="Test",state="AZ",role="fixed",longitude=-110,latitude=32)
  list(station=station,cache=list(uid=1L,as_of=as.Date("2026-11-03"),daily=daily))
}
testthat::test_that("prepared references match fresh samples, including gaps and leap days", {
  withr::local_dir(station_reuse_test_root)
  x<-reuse_fixture();context<-station_presets_context(TRUE)
  x$cache$daily$numeric_value[x$cache$daily$date%in%as.Date(c("2000-06-20","2000-06-21","2000-06-22"))&x$cache$daily$variable=="maxt"]<-NA_real_
  prepared<-station_reuse_prepare(x$cache$daily,as.Date("2026-11-03"),station_presets_context())
  for(period in c("monsoon","water_year"))for(end in c("2026-09-30","2024-02-29","2024-03-01","2026-11-03")) {
    end<-as.Date(end)
    if(period=="monsoon"&&format(end,"%m-%d")!="09-30")next
    for(variable in c("pcpn","tmean")) {
      fresh<-context$acis_station_reference_windows(x$cache$daily,variable,end,period=period)
      fast<-station_reuse_samples(prepared,variable,end,period)
      rownames(fast)<-rownames(fresh)<-NULL
      testthat::expect_equal(fast,fresh,tolerance=1e-10)
    }
  }
})
testthat::test_that("new-day reuse is exact and revisions invalidate the affected calculations", {
  withr::local_dir(station_reuse_test_root)
  x<-reuse_fixture();dir<-tempfile();dir.create(dir);withr::defer(unlink(dir,recursive=TRUE))
  before<-x$cache;before$daily<-before$daily[before$daily$date<as.Date("2026-11-03"),];before$as_of<-as.Date("2026-11-02")
  first<-station_reuse_run(x$station,list(before),before$as_of,dir)
  testthat::expect_equal(first$summary$reference_built,1L)
  next_day<-station_reuse_run(x$station,list(x$cache),x$cache$as_of,dir)
  testthat::expect_equal(next_day$summary$reference_hits,1L)
  testthat::expect_equal(next_day$summary$monsoon_hits,1L)
  testthat::expect_equal(next_day$summary$water_year_built,1L)
  fresh<-station_reuse_run(x$station,list(x$cache),x$cache$as_of,tempfile(),force=TRUE)
  testthat::expect_equal(next_day$rows,fresh$rows,tolerance=1e-10)
  # A revised water-year observation rebuilds only its current summary.
  revised<-x$cache;ix<-which(revised$daily$date=="2026-10-10"&revised$daily$variable=="pcpn")
  revised$daily$numeric_value[ix]<-2
  changed<-station_reuse_run(x$station,list(revised),revised$as_of,dir)
  testthat::expect_equal(changed$summary$reference_hits,1L)
  testthat::expect_equal(changed$summary$monsoon_hits,1L)
  testthat::expect_equal(changed$summary$water_year_built,1L)
  # A historical revision changes the reference identity for both presets.
  revised$daily$numeric_value[which(revised$daily$date=="2001-07-01"&revised$daily$variable=="pcpn")]<-4
  historical<-station_reuse_run(x$station,list(revised),revised$as_of,dir)
  testthat::expect_equal(historical$summary$reference_built,1L)
  testthat::expect_equal(historical$summary$monsoon_built,1L)
  # A corrupt reference is rebuilt rather than trusted.
  ref<-tail(list.files(file.path(dir,"references"),pattern="[.]rds$",full.names=TRUE),1)
  writeLines("corrupt",ref)
  testthat::expect_null(station_reuse_read(ref,sub("[.]rds$","",basename(ref))))
})
testthat::test_that("fast rows match the original calculation without future observation leakage", {
  withr::local_dir(station_reuse_test_root)
  x<-reuse_fixture();context<-station_presets_context(TRUE)
  context$acis_station_freeze_season<-function(...)list(count=NA_integer_,normal=NA_real_,anomaly=NA_real_,normal_years=0L,start=NA_character_,end=NA_character_)
  dir<-tempfile();withr::defer(unlink(dir,recursive=TRUE))
  fast<-station_reuse_run(x$station,list(x$cache),x$cache$as_of,dir)
  for(period in c("monsoon","water_year")) {
    w<-station_preset_window(x$cache$as_of,period)
    original<-withr::with_envvar(c(SWC_TIMING_ENABLED="false"),context$acis_station_explorer_rows(x$station,w$end,caches=list(x$cache),periods=period))
    original$as_of<-as.character(x$cache$as_of);original$period_end<-as.character(w$end)
    actual<-fast$rows[fast$rows$period==period,];rownames(actual)<-rownames(original)<-NULL
    testthat::expect_equal(actual,original,tolerance=1e-10)
  }
})
testthat::test_that("full preset rows retain correctness at season boundaries and leap transitions", {
  withr::local_dir(station_reuse_test_root)
  x<-reuse_fixture();context<-station_presets_context(TRUE)
  context$acis_station_freeze_season<-function(...)list(count=NA_integer_,normal=NA_real_,anomaly=NA_real_,normal_years=0L,start=NA_character_,end=NA_character_)
  directory<-tempfile();withr::defer(unlink(directory,recursive=TRUE))
  for(snapshot in c("2026-06-14","2026-06-15","2026-09-30","2026-10-01","2024-02-28","2024-02-29","2024-03-01")) {
    fast<-station_reuse_run(x$station,list(x$cache),as.Date(snapshot),directory)
    for(period in c("monsoon","water_year")) {
      w<-station_preset_window(snapshot,period)
      expected<-withr::with_envvar(c(SWC_TIMING_ENABLED="false"),context$acis_station_explorer_rows(x$station,w$end,caches=list(x$cache),periods=period))
      expected$as_of<-snapshot;expected$period_end<-as.character(w$end)
      actual<-fast$rows[fast$rows$period==period,];rownames(actual)<-rownames(expected)<-NULL
      testthat::expect_equal(actual,expected,tolerance=1e-10)
    }
  }
})
