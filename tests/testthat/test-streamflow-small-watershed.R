small_root<-normalizePath(testthat::test_path("../.."),winslash="/",mustWork=TRUE)
withr::local_dir(small_root)
source("R/streamflow-small-watershed.R")
testthat::test_that("candidate roster is distinct and balanced without changing the accepted network",{
 a<-small_flow_candidates();b<-streamflow_network_sites()
 testthat::expect_equal(nrow(a),12L);testthat::expect_equal(anyDuplicated(a$id),0L);testthat::expect_equal(as.integer(table(a$state)),c(6L,6L));testthat::expect_false(any(a$id%in%b$id));testthat::expect_equal(nrow(b),32L)
 testthat::expect_error(benchmark_small_flow(download=FALSE),"requires downloads")
})
testthat::test_that("paired gates reject incomplete, cold or excessive workloads",{
 a<-data.frame(complete_source_refresh=TRUE,metadata_requests=0,statistics_requests=0,bootstrap_gauges=0,seconds=10,cutoff="2026-11-29",configured=32,requests=32,transferred_bytes=200)
 b<-a;b$configured<-40;b$requests<-40;b$seconds<-14
 testthat::expect_true(small_flow_pair(a,b,1)$pass);testthat::expect_equal(small_flow_pair(a,b,1)$additions,8)
 b$seconds<-26;testthat::expect_false(small_flow_pair(a,b,1)$pass)
 b$seconds<-14;b$complete_source_refresh<-FALSE;testthat::expect_false(small_flow_pair(a,b,1)$pass)
 b$complete_source_refresh<-TRUE;b$metadata_requests<-1;testthat::expect_false(small_flow_pair(a,b,1)$pass)
 b$metadata_requests<-0;b$requests<-61;testthat::expect_false(small_flow_pair(a,b,1)$pass)
})
testthat::test_that("source strings are escaped in coverage tables",{
 testthat::expect_identical(small_flow_safe_text('<a href="x">&'),"&lt;a href=&quot;x&quot;&gt;&amp;")
 testthat::expect_identical(small_flow_safe_text(NA_character_),"Unavailable")
})

testthat::test_that("live multi-network runs require a private API key before requests",{
 withr::local_envvar(c(USGS_API_KEY=""))
 testthat::expect_error(assess_small_flow(download=TRUE),"USGS_API_KEY")
 testthat::expect_error(benchmark_small_flow(download=TRUE),"USGS_API_KEY")
})
