repair_root<-normalizePath(testthat::test_path("../.."),winslash="/",mustWork=TRUE)
repair_env<-new.env(parent=globalenv())
sys.source(file.path(repair_root,"R/streamflow-pilot.R"),repair_env)
sys.source(file.path(repair_root,"R/streamflow-network.R"),repair_env)
repair_series<-function(id,end,begin="1998-07-23")list(id=id,properties=list(
  statistic_id="00003",unit_of_measure="ft^3/s",computation_period_identifier="Daily",
  primary="Primary",begin=begin,end=end))
repair_stale<-list(repair_series("old","2011-09-29","1905-10-01"),repair_series("active","2026-11-25"))
repair_fresh<-list(repair_stale[[1]],repair_series("active","2026-12-03"))

testthat::test_that("Tucson stale cached bounds are repaired once before selecting a series",{
  metrics<-new.env();metrics$requests<-0L;calls<-list()
  request<-function(collection,params,refresh_override=FALSE,metadata_repair=FALSE){
    calls[[length(calls)+1L]]<<-list(refresh=refresh_override,repair=metadata_repair)
    testthat::expect_identical(collection,"time-series-metadata")
    testthat::expect_identical(params$monitoring_location_id,"USGS-09482500")
    if(refresh_override){metrics$requests<-metrics$requests+1L;repair_fresh}else repair_stale
  }
  selected<-repair_env$streamflow_resolve_primary("USGS-09482500",as.Date("2026-12-03"),request,TRUE,metrics)
  testthat::expect_identical(selected$id,"active")
  testthat::expect_length(calls,2L)
  testthat::expect_identical(calls[[2]],list(refresh=TRUE,repair=TRUE))
  # The repaired cache is reused on the next run, with no additional repair.
  calls<-list()
  request<-function(...){calls[[length(calls)+1L]]<<-TRUE;repair_fresh}
  testthat::expect_identical(repair_env$streamflow_resolve_primary("USGS-09482500",as.Date("2026-12-04"),request,TRUE,metrics)$id,"active")
  testthat::expect_length(calls,1L)
})

testthat::test_that("offline, fresh ambiguous and failed repairs never select an arbitrary series",{
  metrics<-new.env();metrics$requests<-0L;n<-0L
  cached<-function(...){n<<-n+1L;repair_stale}
  testthat::expect_error(repair_env$streamflow_resolve_primary("USGS-09482500",as.Date("2026-12-03"),cached,FALSE,metrics),"exactly one")
  testthat::expect_equal(n,1L)
  live<-function(...){n<<-n+1L;metrics$requests<-metrics$requests+1L;repair_stale}
  n<-0L
  testthat::expect_error(repair_env$streamflow_resolve_primary("USGS-09482500",as.Date("2026-12-03"),live,TRUE,metrics),"exactly one")
  testthat::expect_equal(n,1L)
  ambiguous<-c(repair_fresh, list(repair_series("also-current","2026-12-03")))
  request<-function(...,refresh_override=FALSE,metadata_repair=FALSE)if(refresh_override)ambiguous else repair_stale
  testthat::expect_error(repair_env$streamflow_resolve_primary("USGS-09482500",as.Date("2026-12-03"),request,TRUE,metrics),"exactly one")
  failed<-function(...,refresh_override=FALSE,metadata_repair=FALSE){if(refresh_override)stop("source unavailable");repair_stale}
  testthat::expect_error(repair_env$streamflow_resolve_primary("USGS-09482500",as.Date("2026-12-03"),failed,TRUE,metrics),"source unavailable")
})

testthat::test_that("metadata repairs cannot bypass per-run, global, rate or time budgets",{
  cache<-tempfile();dir.create(cache);withr::defer(unlink(cache,recursive=TRUE))
  request<-function(metrics,limit=60L)repair_env$streamflow_request("time-series-metadata",
    list(monitoring_location_id="USGS-09482500"),cache_dir=cache,refresh=TRUE,
    download=TRUE,metrics=metrics,request_limit=limit,metadata_repair=TRUE)
  metrics<-new.env();metrics$metadata_repair_requests<-2L;metrics$requests<-42L
  testthat::expect_error(request(metrics),"repair budget")
  testthat::expect_equal(metrics$requests,42L)
  metrics$metadata_repair_requests<-0L;metrics$requests<-60L
  testthat::expect_error(request(metrics),"request budget")
  metrics$requests<-42L;metrics$halt_on_rate_limit<-TRUE;metrics$rate_limited<-TRUE
  testthat::expect_error(request(metrics),"rate limit")
  metrics$rate_limited<-FALSE;metrics$deadline<-Sys.time()-1
  testthat::expect_error(request(metrics),"source-time budget")
  testthat::expect_equal(metrics$metadata_repair_requests,0L)
  testthat::expect_length(list.files(cache),0L)
  testthat::expect_error(repair_env$streamflow_request("daily",refresh=TRUE,metadata_repair=TRUE),"explicit series-metadata")
})

testthat::test_that("only counted bounded series repairs qualify for the daily metadata allowance",{
  budget<-repair_env$streamflow_network_metadata_budget
  testthat::expect_true(budget(list(metadata_requests=0L)))
  testthat::expect_false(budget(list(metadata_requests=1L)))
  for(n in 0:2)testthat::expect_true(budget(list(metadata_requests=n,metadata_repair_requests=n)))
  testthat::expect_false(budget(list(metadata_requests=3L,metadata_repair_requests=3L)))
  testthat::expect_false(budget(list(metadata_requests=2L,metadata_repair_requests=1L)))
  testthat::expect_false(budget(list(metadata_requests=NA,metadata_repair_requests=1L)))
})

testthat::test_that("the network builds the repaired gauge, accounts for repairs and preserves older history",{
  withr::local_dir(repair_root)
  root<-paste0("data/diagnostics/streamflow-metadata-test-",basename(tempfile()))
  dir.create(root,recursive=TRUE);withr::defer(unlink(root,recursive=TRUE))
  env<-new.env(parent=globalenv())
  sys.source("R/streamflow-pilot.R",env);sys.source("R/streamflow-network.R",env)
  env$Sys.Date<-function()as.Date("2026-12-04")
  repaired<-FALSE
  env$streamflow_request<-function(collection,params=list(),cache_dir,download,refresh,metrics,request_limit,metadata_repair=FALSE){
    reused<-!(collection=="daily"||metadata_repair)
    if(is.null(metrics$requests))metrics$requests<-0L
    if(!reused)metrics$requests<-metrics$requests+1L
    if(metadata_repair){metrics$metadata_repair_requests<-1L;repaired<<-TRUE}
    metrics$rows[[length(metrics$rows)+1L]]<-data.frame(collection=collection,page=1L,reused=reused,
      transferred_bytes=if(reused)0L else 100L,cache_bytes=100L,features=1L,seconds=0,
      fetched_utc="2026-12-04T00:00:00Z")
    switch(collection,
      "latest-daily"=list(list(properties=list(monitoring_location_id="USGS-09482500",time_series_id="active",
        parameter_code="00060",statistic_id="00003",unit_of_measure="ft^3/s",time="2026-12-03",
        value="2",approval_status="Provisional"),geometry=list(coordinates=list(-111,32)))),
      "monitoring-locations/USGS-09482500"=list(list(id="USGS-09482500",
        properties=list(state_code="04",site_type_code="ST",monitoring_location_name="Santa Cruz (Tucson)"),
        geometry=list(coordinates=list(-111,32)))),
      "time-series-metadata"=if(repaired)repair_fresh else repair_stale,
      "daily"=list(list(properties=list(monitoring_location_id="USGS-09482500",time_series_id="active",
        parameter_code="00060",statistic_id="00003",unit_of_measure="ft^3/s",time="2026-12-03",
        value="2",approval_status="Provisional"),geometry=list(coordinates=list(-111,32)))))
  }
  # Isolate previously verified rolling state; exercise the real builder and accounting.
  env$streamflow_network_provider<-function(state_dir,mode,download,events)function(id,series,start,cutoff,request){
    features<-request("daily",list(),refresh_override=TRUE)
    events$rows[[1]]<-data.frame(id=id,status="UPDATED",bootstrap=FALSE,query_days=14L,changed_dates=1L,note="")
    env$streamflow_rows(features,id,series)
  }
  env$add_streamflow_statistics<-function(directory,...){
    p<-jsonlite::read_json(file.path(directory,"streamflow-data.json"))
    p$gauges[[1]]$historical_samples<-30L
    jsonlite::write_json(p,file.path(directory,"streamflow-data.json"),auto_unbox=TRUE)
    write.csv(data.frame(id="USGS-09482500",days_supported=366L),file.path(directory,"statistics-availability.csv"),row.names=FALSE)
    list(workload=list(requests=0L,transferred_bytes=0L))
  }
  sites<-data.frame(id="USGS-09482500",state="AZ",river="Santa Cruz (Tucson)",role="Test",management_note="Test")
  first<-env$run_streamflow_network(as.Date("2026-12-03"),"incremental_live",TRUE,root=root,sites=sites)
  testthat::expect_equal(first$summary$built,1L)
  testthat::expect_equal(first$summary$metadata_requests,1L)
  testthat::expect_equal(first$summary$metadata_repair_requests,1L)
  testthat::expect_true(first$summary$within_runtime_target)
  payload<-jsonlite::read_json(file.path(first$viewer,"streamflow-data.json"))
  testthat::expect_identical(payload$gauges[[1]]$series_id,"active")
  # Simulate a report written before the repair counter existed.
  history<-read.csv(file.path(root,"benchmark-history.csv"))
  history$metadata_repair_requests<-NULL
  write.csv(history,file.path(root,"benchmark-history.csv"),row.names=FALSE)
  next_run<-env$run_streamflow_network(as.Date("2026-12-03"),"incremental_live",TRUE,root=root,sites=sites)
  testthat::expect_equal(next_run$summary$metadata_repair_requests,0L)
  testthat::expect_equal(next_run$summary$metadata_requests,0L)
  testthat::expect_true(next_run$summary$within_runtime_target)
  testthat::expect_equal(nrow(read.csv(file.path(root,"benchmark-history.csv"))),2L)
})
