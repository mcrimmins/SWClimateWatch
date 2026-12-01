# Site-only deployment entry point for the Southwest Climate Watch website.
# Source this file from the project root in RStudio to render, validate, and
# upload site/_site/ to the confirmed live S3 prefix by default, or to the
# SWC_S3_DESTINATION staging prefix when that is set. This changes remote objects.
# It does not download or process new PRISM data, and it does not delete remote
# objects that are absent locally.

source(file.path("scripts", "deploy-site-s3.R"))
source(file.path("scripts", "load-daily-publish.R"))

swc_site_publish_started <- Sys.time()
swc_site_destination <- swc_daily_publish_destination()
if(tolower(Sys.getenv("SWC_DAILY_WY2025_STAGING"))=="true") {
  source("R/daily-explorer-wy2025-staging.R")
  wy2025_staging_guard(swc_site_destination)
}
if(tolower(Sys.getenv("SWC_DAILY_ARCHIVE_STAGING"))=="true") {
  source("R/daily-explorer-archive-staging.R")
  daily_archive_staging_guard()
}
if(tolower(Sys.getenv("SWC_NWS_HAZARDS"))=="true") {
  source("R/nws-hazards-daily.R")
  nws_hazards_daily_guard()
}
if(tolower(Sys.getenv("SWC_NWS_HAZARDS_STAGING"))=="true") {
  source("R/nws-hazards-staging.R")
  nws_hazards_staging_guard()
}
if(tolower(Sys.getenv("SWC_STORM_REPORTS_STAGING"))=="true") {
  source("R/storm-reports-staging.R")
  storm_reports_staging_guard()
}
swc_site_weather_expected <- swc_daily_publish_weather_expected()
swc_site_weather_report <- NULL
swc_site_weather_valid <- TRUE
swc_ntfy_send_safe("started", paste0("Site-only publication started: ",
                                     swc_site_destination))
swc_publish_result <- tryCatch({
  swc_ntfy_send_safe("progress", "Rendering and validating the site, then syncing it to S3.")
  result <- deploy_swc_site(
    destination = swc_site_destination,
    region = "us-west-2",
    dry_run = FALSE,
    delete = FALSE,
    render = TRUE,
    extra_validation = function(output_dir) {
      if(tolower(Sys.getenv("SWC_EXPLORER_FRAME_SIZING_CHECK"))=="true") {
        source("R/explorer-frame-sizing.R",local=TRUE)
        check_explorer_frame_assets(output_dir)
        source("R/streamflow-expansion-daily.R",local=TRUE)
        source("R/streamflow-flood-daily.R",local=TRUE)
        report<-read.csv(file.path(flood_daily_root(),"workflow-status.csv"),stringsAsFactors=FALSE)
        check_streamflow_expansion_daily(report$run_date)
      }
      if(tolower(Sys.getenv("SWC_STORM_REPORTS"))=="true") {
        source("R/storm-reports-daily.R",local=TRUE)
        validate_storm_reports_daily(output_dir)
      }
      if(tolower(Sys.getenv("SWC_STORM_REPORTS_STAGING"))=="true") {
        source("R/storm-reports-staging.R",local=TRUE)
        storm_reports_staging_guard()
        validate_storm_reports_publication("site/daily-explorer")
        validate_storm_reports_publication(file.path(output_dir,"daily-explorer"))
      }
      swc_daily_publish_validate_snow(output_dir)
      swc_daily_publish_validate_stations(output_dir)
      assessment <- swc_daily_publish_validate_weather(output_dir,
        expected_enabled=swc_site_weather_expected,
        report_dir=file.path("data","diagnostics","weather-publication-status"))
      swc_site_weather_valid <<- isTRUE(assessment)
      swc_site_weather_report <<- attr(assessment,"weather_report")
      if(tolower(Sys.getenv("SWC_NWS_HAZARDS"))=="true") {
        source("R/nws-hazards-daily.R",local=TRUE)
        validate_nws_hazards_daily(output_dir)
      }
      if(tolower(Sys.getenv("SWC_NWS_HAZARDS_STAGING"))=="true") {
        source("R/nws-hazards-staging.R",local=TRUE)
        nws_hazards_staging_guard()
        validate_nws_hazards_publication("site/daily-explorer")
        validate_nws_hazards_publication(file.path(output_dir,"daily-explorer"))
      }
    }
  )
  result$elapsed_seconds <- round(as.numeric(difftime(
    Sys.time(), swc_site_publish_started, units = "secs")), 3)
  result$weather_validation <- swc_site_weather_valid
  result$weather_report <- swc_site_weather_report
  lines <- c(paste0("Site-only publication complete in ",
                    swc_publish_elapsed(result$elapsed_seconds), "."),
             sprintf("Validated maps: %d/%d current, %d/%d historic passed.",
                     result$validation$current_passed,
                     result$validation$current_total,
                     result$validation$archive_passed,
                     result$validation$archive_total),
             if (identical(swc_site_destination,
                           swc_daily_publish_live_destination()))
               "https://cales.arizona.edu/climate/watch/"
             else paste0("S3 destination: ", swc_site_destination))
  if(is.data.frame(swc_site_weather_report)) {
    coverage<-swc_site_weather_report
    lines<-c(lines,sprintf("Weather check: %s; %d/%d recent dates, %d/%d Explorer dates; %d wind overlays withheld.",
      coverage$status,coverage$recent_available,coverage$recent_expected,
      coverage$available_dates,coverage$explorer_dates,coverage$wind_withheld_dates))
    if(!swc_site_weather_valid) swc_ntfy_send_safe("warning",
      "Weather publication validation failed; the optional panel was disabled. Core publication continued.")
  }
  message(paste(lines, collapse = "\n"))
  swc_ntfy_send_safe("success", paste(lines, collapse = "\n"))
  result
}, error = function(error) {
  duration <- swc_publish_elapsed(as.numeric(difftime(
    Sys.time(), swc_site_publish_started, units = "secs")))
  message("Site-only publication failed after ", duration, ".")
  swc_ntfy_send_safe("error", paste0(
    "Site-only publication failed after ", duration,
    ". Check the RStudio console for details."))
  stop(error)
})
