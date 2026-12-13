source(testthat::test_path("..","..","R","home-impact-static-pilot.R"))

testthat::test_that("static summary selects thirty actual days across month boundaries", {
  dates<-as.character(seq(as.Date("2026-08-31"),as.Date("2026-09-30"),by="day"))
  days<-setNames(lapply(dates,function(d)list(date=d,status="EMPTY",reports=list())),dates)
  report<-function(id,time)list(id=id,valid=time,state="AZ",type="RAIN",lat=32,lon=-110,
    magnitude="1",unit="INCH",qualifier="Measured",city="Test",source="Public",remark="",product_id="")
  days[[1]]$reports<-list(report("before","2026-08-31T11:59:00Z"),report("start","2026-08-31T12:00:00Z"))
  days[[length(days)]]$reports<-list(report("end","2026-09-30T12:00:00Z"))
  x<-list(report_days=days,manifest=list(stale_dates=list()),hazard=list(start="2026-08-01",end_exclusive="2026-10-01",events=list()),
    flow=list(gauges=list()),hydro=list(),fire=list(cases=list(list(start="2026-08-01",end_exclusive="2026-10-01"))),
    fire_cases=list(list(incidents=list(list(id="f",type="WF",state="AZ",discovered="2026-08-31T12:00:00Z",updated="2026-09-01T12:00:00Z",lat=32,lon=-110)))))
  c<-home_static_case(x,"2026-09-30","Thirty days")
  testthat::expect_equal(c$window$days,30L)
  testthat::expect_equal(c$window$start,"2026-08-31T12:00:00Z")
  testthat::expect_equal(c$reports$count,1L)
  testthat::expect_equal(c$fires$count,1L)
  testthat::expect_equal(c$reports$expected_days,31L)
  testthat::expect_true(c$reports$complete)
  testthat::expect_false(home_static_case(x,"2026-09-30","Partial",TRUE)$reports$complete)
})
testthat::test_that("static summary counts retain zero, missing size and unmapped records", {
  reports<-list(list(type="HAIL",lat=32,lon=-110),list(type="HAIL",lat=NULL,lon=NULL),list(type="RAIN",lat=33,lon=-109))
  fires<-list(list(state="AZ",acres=0),list(state="NM",acres=NULL),list(state="AZ",acres=100))
  c<-list(reports=list(rows=reports,count=3,unmapped=1),fires=list(rows=fires,count=3,unmapped=3))
  r<-home_static_table(c);f<-home_static_table(c,TRUE)
  testthat::expect_equal(r$value[r$label=="All available reports"],"3")
  testthat::expect_equal(r$value[r$label=="Hail"],"2")
  testthat::expect_equal(r$value[r$label=="Without map location"],"1")
  testthat::expect_equal(nrow(home_static_points(reports)),2L)
  testthat::expect_equal(f$value[f$label=="Size unavailable"],"1")
  testthat::expect_equal(f$value[f$label=="Arizona / New Mexico"],"2 / 1")
  testthat::expect_equal(f$value[f$label=="Largest reported size"],"100 acres")
  testthat::expect_equal(as.character(home_static_size(c(0,10,100,1000,NA))),c("<10","10-99","100-999",">=1,000","Unavailable"))
  c$fires$rows<-list();c$fires$count<-0L;c$fires$unmapped<-0L
  testthat::expect_equal(home_static_table(c,TRUE)$value[3],"Unavailable")
  testthat::expect_equal(nrow(home_static_table(c,TRUE)),3L)
})

testthat::test_that("readable labels and distinct water-related colors retain report categories", {
  testthat::expect_equal(home_static_label("TSTM WND GST"),"Thunderstorm wind gust")
  testthat::expect_equal(home_static_label("NON-TSTM WND GST"),"Other wind gust")
  testthat::expect_length(unique(vapply(c("FLASH FLOOD","FLOOD","RAIN"),home_static_color,character(1))),3L)
})

testthat::test_that("compact preview links to matching figures and preserves partial coverage", {
  c<-list(label="Active <review>",window=list(date="2026-09-30",start="2026-08-31T12:00:00Z"),partial_demo=TRUE,
    reports=list(count=302,complete=FALSE),fires=list(count=202,complete=TRUE))
  html<-home_static_preview(list(c))
  for(text in c('href="2026-09-30-1.png"','src="2026-09-30-1-preview.png"',
    'Reports: PARTIAL','302','202','Active &lt;review&gt;','archive/wy2026/'))testthat::expect_match(html,text,fixed=TRUE)
})
