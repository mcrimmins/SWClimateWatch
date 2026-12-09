source(testthat::test_path("..","..","R","conditions-synopsis-impacts-pilot.R"))

impact_test_cache<-function() {
  days<-setNames(lapply(as.character(seq(as.Date("2026-09-01"),as.Date("2026-09-30"),by="day")),
    function(d)list(date=d,status="EMPTY",reports=list())),as.character(seq(as.Date("2026-09-01"),as.Date("2026-09-30"),by="day")))
  r<-list(id="r1",valid="2026-09-07T12:00:00Z",state="AZ",type="FLASH FLOOD",remark="Road closed <bridge>.",
    city="Test place",source="Emergency Manager",product_id="202609071300-KTWC-NWUS55-LSRTWC")
  days[["2026-09-07"]]$reports<-list(r,r)
  s<-list(start="2026-09-07T11:00:00Z",end="2026-09-07T13:00:00Z",states=list("AZ"))
  list(manifest=list(end_exclusive="2026-10-01",stale_dates=list()),report_days=days,
    hazard=list(start="2026-09-01",end_exclusive="2026-10-01",
      events=list(list(id="event1",title="Flood Warning",segments=list(s,s)))),
    flow=list(start="2026-09-01",cutoff="2026-09-30",gauges=list(list(id="g1",name="Gauge",state="AZ",usgs_url="https://example.org/",management_note="Managed"))),
    hydro=list(list(rows=list(list(date="2026-09-08",cfs=0,p10=1,p90=10,history_supported=TRUE,sample_count=30,
      approval="Provisional",qualifier=""),list(date="2026-09-09",cfs=100,p10=1,p90=10,history_supported=TRUE)))),
    fire=list(built_utc="2026-11-01T00:00:00Z",cases=list(list(start="2025-10-01",end_exclusive="2026-10-01"))),
    fire_cases=list(list(incidents=list(list(id="fire1",state="AZ",type="WF",discovered="2026-09-07T12:00:00Z",
      updated="2026-11-01T00:00:00Z",source_url="https://example.org/fire",acres=500),
      list(id="rx1",state="AZ",type="RX",discovered="2026-09-07T12:00:00Z",updated="2026-11-01T00:00:00Z")))))
}

testthat::test_that("summary periods and individual event dates are explicit", {
  label<-impact_synopsis_window_label(impact_synopsis_window("2027-01-03"))
  testthat::expect_match(label,"Dec 27, 2026 at 12:00 UTC through Jan 3, 2027 at 12:00 UTC",fixed=TRUE)
  testthat::expect_match(label,"starting time included, ending time excluded",fixed=TRUE)
  testthat::expect_match(label,"daily mean for Jan 3, 2027",fixed=TRUE)
  testthat::expect_identical(impact_synopsis_time_label(NULL),"event time unavailable")
  x<-impact_test_cache();c<-impact_synopsis_case(x,"2026-09-08")
  report<-Filter(function(b)b$source=="reports",c$selected)[[1L]]
  testthat::expect_match(report$text,"event time of Sep 7, 2026 at 12:00 UTC",fixed=TRUE)
  testthat::expect_false(grepl("13:00 UTC",report$text,fixed=TRUE))
  fire<-Filter(function(b)b$source=="wildfire",c$selected)[[1L]]
  testthat::expect_match(fire$text,"discovery dates (UTC): Sep 7, 2026",fixed=TRUE)
  testthat::expect_match(impact_synopsis_discovery_dates(list(list(discovered="2026-09-07T23:00:00Z"),
    list(discovered="2026-09-02T01:00:00Z"),list(discovered="2026-09-07T12:00:00Z"))),
    "Sep 2, 2026; Sep 7, 2026",fixed=TRUE)
  testthat::expect_match(Filter(function(b)b$source=="flow",c$selected)[[1L]]$text,"On Sep 8, 2026",fixed=TRUE)
})

testthat::test_that("noon endpoints, duplicate reports and unique hazard events agree", {
  x<-impact_test_cache()
  c<-impact_synopsis_case(x,"2026-09-08",7L)
  testthat::expect_equal(c$window$start,"2026-09-01T12:00:00Z")
  testthat::expect_equal(c$window$end_exclusive,"2026-09-08T12:00:00Z")
  testthat::expect_equal(c$reports$count,1L)
  testthat::expect_equal(c$hazards$count,1L)
  x$report_days[["2026-09-08"]]$reports<-list(within(x$report_days[["2026-09-07"]]$reports[[1]],{
    id<-"boundary";valid<-"2026-09-08T12:00:00Z"}))
  testthat::expect_equal(impact_synopsis_case(x,"2026-09-08")$reports$count,1L)
  x$report_days[["2026-09-01"]]$reports<-list(within(x$report_days[["2026-09-07"]]$reports[[1]],{
    id<-"included";valid<-"2026-09-01T12:00:00Z"}))
  testthat::expect_equal(impact_synopsis_case(x,"2026-09-08")$reports$count,2L)
})
testthat::test_that("partial/stale coverage withholds reports instead of declaring quiet", {
  x<-impact_test_cache();x$report_days[["2026-09-02"]]<-NULL
  c<-impact_synopsis_case(x,"2026-09-08")
  testthat::expect_false(c$reports$complete)
  testthat::expect_false(any(vapply(c$candidates,function(b)b$source=="reports",logical(1))))
  x<-impact_test_cache();x$manifest$stale_dates<-list("2026-09-02")
  testthat::expect_false(impact_synopsis_case(x,"2026-09-08")$reports$complete)
})
testthat::test_that("flow keeps zero, uses endpoint only and withholds unsupported history", {
  x<-impact_test_cache();c<-impact_synopsis_case(x,"2026-09-08")
  testthat::expect_equal(c$flow$low,1L);testthat::expect_equal(c$flow$high,0L)
  testthat::expect_equal(c$flow$eligible,1L)
  x$hydro[[1]]$rows[[1]]$history_supported<-FALSE
  c<-impact_synopsis_case(x,"2026-09-08")
  testthat::expect_equal(c$flow$eligible,0L)
  testthat::expect_false(any(vapply(c$selected,function(b)b$source=="flow",logical(1))))
})
testthat::test_that("wildfire discovery is distinct from later acreage and prescribed fire", {
  x<-impact_test_cache();c<-impact_synopsis_case(x,"2026-09-08")
  testthat::expect_equal(c$wildfire$new,1L)
  testthat::expect_lte(length(c$selected),3L)
  testthat::expect_match(paste(vapply(c$selected,`[[`,character(1),"text"),collapse=" "),"do not establish area burned")
  html<-impact_synopsis_html(list(cases=list(c)))
  testthat::expect_match(html,"&lt;bridge&gt;",fixed=TRUE)
  testthat::expect_false(grepl("Road closed <bridge>",html,fixed=TRUE))
  testthat::expect_match(html,"not observed impacts",fixed=TRUE)
})
testthat::test_that("rainfall incompatible units are excluded and selections are reproducible", {
  x<-impact_test_cache();r<-x$report_days[["2026-09-07"]]$reports[[1]]
  r$type<-"RAIN";r$unit<-"MM";r$magnitude<-"900";r$id<-"rain"
  x$report_days[["2026-09-07"]]$reports<-list(r)
  c<-impact_synopsis_case(x,"2026-09-08")
  testthat::expect_false(any(vapply(c$candidates,function(b)b$source=="reports",logical(1))))
  cases<-impact_synopsis_select(x)
  testthat::expect_equal(nrow(cases),2L)
  testthat::expect_gte(abs(as.numeric(as.Date(cases$date[1])-as.Date(cases$date[2]))),7L)
  testthat::expect_identical(cases,impact_synopsis_select(x))
  testthat::expect_error(impact_synopsis_window("2026-09-01",5L),"1, 7 or 30")
})

testthat::test_that("quiet complete sources produce no forced narrative, contradictory fires are excluded", {
  x<-impact_test_cache();x$report_days[["2026-09-07"]]$reports<-list()
  x$hazard$events<-list();x$hydro[[1]]$rows<-list();x$fire_cases[[1]]$incidents<-list()
  c<-impact_synopsis_case(x,"2026-09-08")
  testthat::expect_true(c$reports$complete)
  testthat::expect_length(c$selected,0L)
  testthat::expect_equal(c$reports$count,0L)
  x<-impact_test_cache();x$fire_cases[[1]]$incidents[[1]]$out<-"2026-09-01T00:00:00Z"
  testthat::expect_equal(impact_synopsis_case(x,"2026-09-08")$wildfire$new,0L)
})

testthat::test_that("a built release replays its facts and rejects changed inputs or HTML", {
  project<-normalizePath(testthat::test_path("..",".."),winslash="/",mustWork=TRUE)
  withr::local_dir(project)
  root<-tempfile("synopsis-impacts-fixture-",tmpdir="data/diagnostics")
  dir.create(root,recursive=TRUE);withr::defer(unlink(root,recursive=TRUE))
  x<-impact_test_cache()
  sources<-list(explorer=file.path(root,"explorer"),flow=file.path(root,"flow"),wildfire=file.path(root,"fire"))
  write<-function(value,path){dir.create(dirname(path),recursive=TRUE,showWarnings=FALSE)
    jsonlite::write_json(value,path,auto_unbox=TRUE,null="null",na="null")}
  manifest<-list(stale_dates=list(),end_exclusive="2026-10-01",days=list())
  for(d in names(x$report_days)) {
    relative<-paste0("reports/",d,".json");path<-file.path(sources$explorer,relative)
    write(list(date=d,reports=x$report_days[[d]]$reports),path)
    manifest$days[[length(manifest$days)+1L]]<-list(date=d,status=x$report_days[[d]]$status,path=relative,md5=unname(tools::md5sum(path)))
  }
  write(manifest,file.path(sources$explorer,"storm-reports-manifest.json"))
  write(x$hazard,file.path(sources$explorer,"hazards/cases/explorer.json"))
  x$flow$gauges[[1]]$hydrograph<-"g1.json"
  write(x$flow,file.path(sources$flow,"streamflow-data.json"));write(x$hydro[[1]],file.path(sources$flow,"g1.json"))
  x$fire$cases[[1]]$data<-"case.json"
  write(x$fire,file.path(sources$wildfire,"wildfire-data.json"));write(x$fire_cases[[1]],file.path(sources$wildfire,"case.json"))
  output<-file.path(root,"review")
  result<-build_synopsis_impacts_pilot(sources,data.frame(label="Fixture",date="2026-09-08",days=7L),output)
  testthat::expect_equal(result$summary$requests,0L)
  testthat::expect_equal(validate_synopsis_impacts_pilot(output)$status,"PASS")
  path<-file.path(sources$flow,"g1.json");bytes<-readBin(path,"raw",n=file.info(path)$size)
  cat(" ",file=path,append=TRUE)
  testthat::expect_error(validate_synopsis_impacts_pilot(output),"Missing or changed")
  writeBin(bytes,path)
  cat("changed",file=file.path(output,"index.html"),append=TRUE)
  testthat::expect_error(validate_synopsis_impacts_pilot(output),"Missing or changed")
})
