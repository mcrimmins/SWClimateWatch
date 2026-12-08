wildfire_test_project<-normalizePath(testthat::test_path("../.."),winslash="/",mustWork=TRUE)
withr::with_dir(wildfire_test_project,source("R/wildfire-pilot.R"))
testthat::test_that("identities, unknown values and timestamps remain distinct",{
  id<-"12345678-abcd-abcd-abcd-123456789abc"
  testthat::expect_identical(wildfire_id(paste0("{",toupper(id),"}")),id)
  testthat::expect_null(wildfire_id("not-an-id"))
  testthat::expect_null(wildfire_number(NULL))
  testthat::expect_null(wildfire_number(-1))
  testthat::expect_identical(wildfire_number(0),0)
  testthat::expect_null(wildfire_number(101,0,100))
  testthat::expect_null(wildfire_time(NULL))
  testthat::expect_identical(wildfire_time(1735689600000),"2025-01-01T00:00:00Z")
})
testthat::test_that("discovery filters are half-open and current is not a historical activity claim",{
  c<-wildfire_cases()[2,]
  q<-wildfire_where(c)
  testthat::expect_match(q,">= DATE '2025-05-01'",fixed=TRUE)
  testthat::expect_match(q,"< DATE '2025-09-01'",fixed=TRUE)
  testthat::expect_match(q,"IsValid = 1",fixed=TRUE)
  testthat::expect_match(q,"IncidentTypeKind = 'FI'",fixed=TRUE)
  testthat::expect_false(grepl("FireDiscoveryDateTime",wildfire_where(wildfire_cases()[1,],current=TRUE)))
  q<-wildfire_carry_where(c)
  testthat::expect_match(q,"FireDiscoveryDateTime < DATE '2025-05-01'",fixed=TRUE)
  testthat::expect_match(q,"FireOutDateTime >= DATE '2025-05-01'",fixed=TRUE)
  testthat::expect_false(grepl("IS NULL",q,fixed=TRUE))
  testthat::expect_match(wildfire_carry_where(c,unknown=TRUE),"FireOutDateTime IS NULL",fixed=TRUE)
  testthat::expect_match(wildfire_carry_where(c,polygon=TRUE,current=TRUE),"attr_FireOutDateTime",fixed=TRUE)
})
testthat::test_that("missing coordinates are excluded rather than mapped at zero; newest identity wins",{
  id<-"12345678-abcd-abcd-abcd-123456789abc"
  a<-list(OBJECTID=1,IrwinID=id,IncidentName="Test",IncidentTypeCategory="WF",POOState="US-AZ",IncidentSize=0,PercentContained=0,ModifiedOnDateTime_dt=1735689600000)
  f<-list(attributes=a,geometry=list(x=-111,y=34));new<-f;new$attributes$OBJECTID<-2;new$attributes$ModifiedOnDateTime_dt<-1735776000000
  bad<-f;bad$geometry<-NULL
  x<-wildfire_normalize(list(f,new,bad),"https://example.test")
  testthat::expect_length(x$incidents,1)
  testthat::expect_equal(x$incidents[[1]]$objectid,2)
  testthat::expect_equal(x$incidents[[1]]$acres,0)
  testthat::expect_equal(x$incidents[[1]]$containment,0)
  testthat::expect_equal(nrow(x$excluded),1)
})
testthat::test_that("polygons match stable identity, retain holes and capture dates",{
  id<-"12345678-abcd-abcd-abcd-123456789abc"
  f<-list(attributes=list(OBJECTID=1,poly_IRWINID=id,poly_PolygonDateTime=1735689600000,poly_DateCurrent=1735689600000,poly_GISAcres=10),
    geometry=list(rings=list(list(c(-111,34),c(-111,35),c(-110,35),c(-110,34),c(-111,34)),
      list(c(-110.8,34.2),c(-110.2,34.2),c(-110.2,34.8),c(-110.8,34.8),c(-110.8,34.2)))))
  x<-wildfire_perimeters(list(f),id)
  testthat::expect_length(x$geo$features,1)
  testthat::expect_equal(x$geo$features[[1]]$properties$captured,"2025-01-01T00:00:00Z")
  g<-x$geo$features[[1]]$geometry
  testthat::expect_identical(g$type,"Polygon")
  testthat::expect_length(g$coordinates,2)
  testthat::expect_length(wildfire_perimeters(list(f),"another-id")$geo$features,0)
})
testthat::test_that("cache-only mode rejects unverified and changed response files",{
  withr::local_dir(tempdir());dir.create("data/raw/wildfire-pilot",recursive=TRUE,showWarnings=FALSE)
  ctx<-wildfire_context(download=FALSE)
  testthat::expect_error(wildfire_get("https://invalid.example/wildfire-test",ctx=ctx),"Verified wildfire cache missing")
  url<-"https://invalid.example/wildfire-cache-integrity-test"
  request<-httr2::req_url_query(httr2::request(url),f="json")
  file<-file.path("data/raw/wildfire-pilot",paste0(digest::digest(request$url,algo="sha256",serialize=FALSE),".json"))
  writeLines('{"count":0}',file)
  saveRDS(list(url=request$url,sha256=digest::digest(file=file,algo="sha256",serialize=FALSE),fetched_utc="2026-11-29T00:00:00Z"),paste0(file,".rds"))
  testthat::expect_equal(wildfire_get(url,ctx=ctx)$count,0)
  writeLines('{"count":100}',file)
  testthat::expect_error(wildfire_get(url,ctx=ctx),"Verified wildfire cache missing")
})
