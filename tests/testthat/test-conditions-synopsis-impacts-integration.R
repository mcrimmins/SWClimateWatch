source(testthat::test_path("..","..","R","conditions-synopsis-impacts-integration.R"))

integration_fixture<-function() {
  e<-list(snapshot_date="2026-09-30",recent=list(facts=data.frame(product=c("pcpn_total_07day","tmean_departure_07day"),
    region="AZNM",status="AVAILABLE_CACHED")),snow_context=list(active=FALSE,status="INACTIVE_SEASON"))
  i<-list(window=list(date="2026-09-30",days=7L,start="2026-09-23T12:00:00Z",end_exclusive="2026-09-30T12:00:00Z"),
    reports=list(count=2,complete=TRUE,available_days=8,expected_days=8),hazards=list(count=1,complete=TRUE),
    flow=list(endpoint="2026-09-30",eligible=2,configured=42),wildfire=list(complete=TRUE,new=1,snapshot_built_utc="2026-11-01T00:00:00Z"),
    selected=list(list(id="report-1",text="An attributed report <test>.",source="reports")))
  base<-paste0('<!doctype html><html><main><h1>Conditions synopsis</h1>',
    '<h2>Past 7 days</h2><ul><li>Unchanged precipitation and temperature.</li></ul>',
    '<a href="support/highlight-1.html">Evidence</a>',
    '<h2>Past 30 days</h2><h2>Water year so far</h2>',
    '<details class="note"><summary>Reading this synopsis</summary><p>Snow inactive.</p></details></main></html>')
  list(e=e,i=i,base=base)
}

testthat::test_that("integration retains climate sections and relocates supporting links", {
  x<-integration_fixture();html<-synopsis_integration_html(x$base,x$e,x$i)
  for(text in c("Unchanged precipitation and temperature.","Past 30 days","Water year so far","Snow inactive."))
    testthat::expect_match(html,text,fixed=TRUE)
  testthat::expect_match(html,'href="baseline/support/highlight-1.html"',fixed=TRUE)
  testthat::expect_match(html,"Reported extremes and impacts",fixed=TRUE)
  testthat::expect_match(html,"An attributed report &lt;test&gt;.",fixed=TRUE)
  testthat::expect_match(html,"../../impacts/index.html#2026-09-30-report-1",fixed=TRUE)
  testthat::expect_identical(x$base,integration_fixture()$base)
})
testthat::test_that("combined HTML round-trips UTF-8 and native Windows text", {
  x<-integration_fixture()
  text<-"Reported rain near Pe\u00f1a Blanca."
  native<-enc2native(text)
  x$i$selected[[1]]$text<-if(identical(enc2utf8(native),text))native else text
  html<-synopsis_integration_html(x$base,x$e,x$i)
  path<-tempfile(fileext=".html");withr::defer(unlink(path))
  writeLines(enc2utf8(html),path,useBytes=TRUE)
  actual<-synopsis_integration_read_html(path)
  testthat::expect_identical(charToRaw(enc2utf8(html)),charToRaw(enc2utf8(actual)))
  testthat::expect_match(actual,"Pe\u00f1a Blanca",fixed=TRUE)
  testthat::expect_match(actual," &middot; ",fixed=TRUE)
  testthat::expect_false(identical(charToRaw(enc2utf8(paste0(html,"changed"))),charToRaw(enc2utf8(actual))))
})

testthat::test_that("different dates or period lengths cannot be joined", {
  x<-integration_fixture();x$i$window$date<-"2026-09-29"
  testthat::expect_error(synopsis_integration_html(x$base,x$e,x$i),"cutoffs must match")
  x<-integration_fixture();x$i$window$days<-30L
  testthat::expect_error(synopsis_integration_html(x$base,x$e,x$i),"seven-day")
  x<-integration_fixture()
  testthat::expect_error(synopsis_integration_html("Unrecognized layout",x$e,x$i),"insertion point changed")
})
testthat::test_that("incomplete sources retain caveats and climate support stays separate", {
  x<-integration_fixture();x$i$reports$complete<-FALSE;x$i$flow$eligible<-0L;x$i$wildfire$complete<-FALSE
  x$e$snow_context<-list(active=TRUE,status="UNAVAILABLE")
  html<-synopsis_integration_html(x$base,x$e,x$i)
  testthat::expect_match(html,"report highlights are withheld",fixed=TRUE)
  testthat::expect_match(html,"does not mean zero flow",fixed=TRUE)
  testthat::expect_match(html,"no inactivity claim",fixed=TRUE)
  testthat::expect_match(html,"not observed damage",fixed=TRUE)
  testthat::expect_equal(synopsis_integration_status(x$e,x$i)$snow,"UNAVAILABLE")
  testthat::expect_equal(synopsis_integration_status(x$e,x$i)$precipitation_7day,"AVAILABLE_CACHED")
})

testthat::test_that("history uses seven calendar dates across leap/year boundaries and shows gaps", {
  testthat::expect_equal(synopsis_history_dates("2026-01-03"),
    c("2026-01-03","2026-01-02","2026-01-01","2025-12-31","2025-12-30","2025-12-29","2025-12-28"))
  testthat::expect_true("2024-02-29"%in%synopsis_history_dates("2024-03-02"))
  testthat::expect_length(synopsis_history_dates("2026-01-03",0L),0L)
  testthat::expect_error(synopsis_history_dates("2026-01-03",30L),"zero or seven")
  h<-data.frame(date=c("2026-01-03","2026-01-02"),path=c("history/2026-01-03/synopsis.html",NA_character_))
  text<-synopsis_history_links(h,prefix="../../")
  testthat::expect_match(text,"../../history/2026-01-03/synopsis.html",fixed=TRUE)
  testthat::expect_match(text,"2026-01-02 - unavailable",fixed=TRUE)
  testthat::expect_false(grepl('href="NA',text,fixed=TRUE))
})
testthat::test_that("saved history keeps its own evidence and is not rewritten on rerun", {
  x<-integration_fixture();root<-tempfile("saved-synopsis-");dir.create(root)
  withr::defer(unlink(root,recursive=TRUE))
  base<-file.path(root,"cases/2026-09-30/baseline");dir.create(base,recursive=TRUE)
  writeLines(x$base,file.path(base,"synopsis.html"),useBytes=TRUE)
  saveRDS(x$e,file.path(base,"integration-evidence.rds"))
  dir.create(file.path(root,"impacts"));writeLines("status,requests\nREADY,0",file.path(root,"impacts/build-summary.csv"))
  x$i$label<-"Fixture";x$i$candidates<-list()
  m<-list(date="2026-09-30",impact=x$i,baseline="cases/2026-09-30/baseline/synopsis.html",
    evidence="cases/2026-09-30/baseline/integration-evidence.rds")
  testthat::expect_equal(synopsis_history_save(root,m),"SAVED_RECONSTRUCTION")
  saved<-file.path(root,"history/2026-09-30")
  snapshot<-synopsis_history_validate(saved)
  testthat::expect_equal(snapshot$date,"2026-09-30")
  testthat::expect_true(file.exists(file.path(saved,"evidence/index.html")))
  page<-synopsis_integration_read_html(file.path(saved,"synopsis.html"))
  testthat::expect_match(page,"not a previously published daily synopsis",fixed=TRUE)
  testthat::expect_match(page,'href="evidence/index.html#',fixed=TRUE)
  before<-unname(tools::md5sum(file.path(saved,"synopsis.html")))
  writeLines("A revised baseline",file.path(base,"synopsis.html"))
  testthat::expect_equal(synopsis_history_save(root,m),"REUSED_SAVED")
  testthat::expect_equal(unname(tools::md5sum(file.path(saved,"synopsis.html"))),before)
  cat("changed",file=file.path(saved,"evidence/index.html"),append=TRUE)
  testthat::expect_error(synopsis_history_validate(saved),"missing or changed")
})

testthat::test_that("daily inputs can support history while precomputed monthly summaries are absent", {
  file<-tempfile();writeLines("fixture",file);withr::defer(unlink(file))
  m<-data.frame(product="daily",aoi_id="az-nm-pad050",variable=c("pcpn","maxt","mint"),
    start_date="2026-10-22",end_date="2026-10-28",path=file)
  testthat::expect_true(synopsis_history_available("2026-10-28",m,FALSE))
  testthat::expect_false(synopsis_history_available("2026-10-29",m,FALSE))
  testthat::expect_false(synopsis_history_available("2026-10-28",m[-1,],FALSE))
})
