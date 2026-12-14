# One local, date-aware PRISM + SNODAS + station update followed by site sync.
.swc_daily_module_files <- Filter(function(x) is.character(x)&&length(x)==1L,
  lapply(sys.frames(),function(frame) frame$ofile))
source(file.path(dirname(tail(.swc_daily_module_files,1)[[1]]),"monthly-publish.R"))
source(file.path(dirname(tail(.swc_daily_module_files,1)[[1]]),"workflow-timing.R"),local=TRUE)
source(file.path(dirname(tail(.swc_daily_module_files,1)[[1]]),"site-cache.R"),local=TRUE)
source(file.path(dirname(tail(.swc_daily_module_files,1)[[1]]),"acis-station-monthly-climatology.R"),local=TRUE)
rm(.swc_daily_module_files)

# ntfy is opt-in. Never store a topic or access token in repository files.
swc_ntfy_notify <- function(event, message, perform = httr2::req_perform) {
  topic <- Sys.getenv("SWC_NTFY_TOPIC", unset = "")
  if (!nzchar(topic)) return(invisible(FALSE))
  if (!grepl("^[A-Za-z0-9_-]{1,64}$", topic)) {
    stop("SWC_NTFY_TOPIC must be 1-64 letters, numbers, dashes, or underscores.",
         call. = FALSE)
  }
  server <- sub("/+$", "", Sys.getenv("SWC_NTFY_SERVER",
                                        unset = "https://ntfy.sh"))
  if (!grepl("^https://[^/?#@]+(/[^?#]*)?$", server)) {
    stop("SWC_NTFY_SERVER must be an HTTPS base URL without credentials or a query.",
         call. = FALSE)
  }
  event <- match.arg(event, c("started", "progress", "warning", "success",
                              "error", "test"))
  priority <- switch(event, started = "2", progress = "2", warning = "4",
                     success = "3", error = "5", test = "3")
  title <- switch(event, started = "Climate Watch: started",
                  progress = "Climate Watch: progress",
                  warning = "Climate Watch: warning",
                  success = "Climate Watch: complete",
                  error = "Climate Watch: failed",
                  test = "Climate Watch: test")
  request <- httr2::request(paste0(server, "/", topic))
  request <- httr2::req_method(request, "POST")
  request <- httr2::req_headers(request, "X-Title" = title,
                                "X-Priority" = priority)
  token <- Sys.getenv("SWC_NTFY_TOKEN", unset = "")
  if (nzchar(token)) {
    request <- httr2::req_headers(request,
                                  Authorization = paste("Bearer", token))
  }
  request <- httr2::req_body_raw(request, charToRaw(as.character(message)),
                                 type = "text/plain; charset=utf-8")
  request <- httr2::req_timeout(request, seconds = 5)
  invisible(perform(request))
}

swc_ntfy_send_safe <- function(event, message, notify = swc_ntfy_notify) {
  tryCatch({
    notify(event, message)
    invisible(TRUE)
  }, error = function(error) {
    # HTTP errors may contain server details; never print a token or topic.
    warning("ntfy notification could not be delivered; continuing. Check the ntfy settings and connection.",
            call. = FALSE)
    invisible(FALSE)
  })
}
# Source scripts/load-daily-publish.R first. No work runs when this file is sourced.

swc_daily_publish_live_destination <- function() {
  "s3://cales-climate-reports/climate/watch/"
}

swc_daily_publish_deploy_script <- function() {
  path <- file.path("scripts", "deploy-site-s3.R")
  if (!file.exists(path)) {
    path <- file.path("..", "..", "scripts", "deploy-site-s3.R")
  }
  if (!file.exists(path) && exists("project_root", inherits = TRUE)) {
    path <- file.path(get("project_root", inherits = TRUE),
                      "scripts", "deploy-site-s3.R")
  }
  if (!file.exists(path)) stop("Cannot find scripts/deploy-site-s3.R.", call. = FALSE)
  path
}

swc_daily_publish_destination <- function(
    destination = Sys.getenv("SWC_S3_DESTINATION", unset = "")) {
  if (length(destination) == 1L && !is.na(destination) &&
      !nzchar(destination)) destination <- swc_daily_publish_live_destination()
  source(swc_daily_publish_deploy_script(), local = TRUE)
  swc_deploy_destination(destination)
}

swc_daily_publish_marker_path <- function(destination) {
  destination <- swc_daily_publish_destination(destination)
  if(identical(tolower(Sys.getenv("SWC_STREAMFLOW")),"true")) {
    source("R/streamflow-daily.R",local=TRUE)
    streamflow_daily_guard()
  }
  if(tolower(Sys.getenv("SWC_DAILY_CONNECTED"))=="true") {
    source("R/daily-explorer-connected-publication.R",local=TRUE)
    connected_publication_guard(destination)
  }
  directory <- file.path("data", "diagnostics", "daily-publish")
  if (identical(destination, swc_daily_publish_live_destination())) {
    return(file.path(directory, "last-success.csv"))
  }
  suffix <- substr(digest::digest(destination, algo = "sha256"), 1L, 12L)
  file.path(directory, paste0("last-success-", suffix, ".csv"))
}

swc_publish_elapsed <- function(seconds) {
  seconds <- max(0, round(as.numeric(seconds)))
  if (seconds >= 3600L) {
    return(sprintf("%dh %02dm %02ds", seconds %/% 3600L,
                   (seconds %% 3600L) %/% 60L, seconds %% 60L))
  }
  if (seconds >= 60L) return(sprintf("%dm %02ds", seconds %/% 60L,
                                     seconds %% 60L))
  sprintf("%ds", seconds)
}

swc_daily_publish_summary_lines <- function(record, prism = NULL, snow = NULL,
                                            stations = NULL, validation = NULL,
                                            failed_stage = NULL,
                                            destination = swc_daily_publish_live_destination(),
                                            explorer = NULL, weather = NULL, monthly = NULL, interactive = NULL, storm_reports = NULL, nws_hazards = NULL, streamflow = NULL, wildfire = NULL) {
  status <- switch(record$status[[1L]],
                   PUBLISHED = "Published", PREVIEW = "Preview complete",
                   SKIPPED_UNCHANGED = "Update complete; upload skipped",
                   FAILED = "Failed", record$status[[1L]])
  first <- paste0("Daily site workflow: ", status, " in ",
                  swc_publish_elapsed(record$elapsed_seconds[[1L]]), ".")
  if (!is.null(failed_stage)) first <- paste0(first, " Stage: ", failed_stage, ".")
  lines <- first
  if (is.list(prism) && is.data.frame(prism$summary) && nrow(prism$summary)) {
    row <- prism$summary[1L, , drop = FALSE]
    changed <- if (!"data_changed" %in% names(row)) "unknown" else
      if (isTRUE(row$data_changed[[1L]])) "changed" else "unchanged"
    if (all(c("downloaded", "downloaded_changed", "processed",
              "maps_rebuilt") %in% names(row))) {
      lines <- c(lines, sprintf(
        "PRISM: %d checked, %d changed, %d processed; maps %s.",
        row$downloaded, row$downloaded_changed, row$processed,
        if (isTRUE(row$maps_rebuilt[[1L]])) "rebuilt" else "skipped"))
    } else lines <- c(lines, paste0("PRISM: data ", changed, "."))
    availability <- prism$availability
    if (is.data.frame(availability) && nrow(availability) &&
        !is.na(availability$selected_date[1L])) {
      lines <- c(lines, paste0("PRISM date: ", availability$selected_date[1L],
        if (availability$status[1L] == "ACCEPTED") " (yesterday available)." else
          paste0(" (", tolower(availability$status[1L]), "; latest complete set retained).")))
    }
  }
  if (is.list(snow) && is.list(snow$maps) && length(snow$maps$status) == 1L) {
    snow_line <- paste0("Snow: ", gsub("_", " ", tolower(snow$maps$status)),
                        if (!is.null(snow$maps$date) &&
                            length(snow$maps$date) == 1L &&
                            !is.na(snow$maps$date))
                          paste0(" (", as.character(snow$maps$date), ")")
                        else "")
    if (is.list(snow$data) && is.data.frame(snow$data$summary) &&
        nrow(snow$data$summary) &&
        "processed_this_run" %in% names(snow$data$summary)) {
      snow_line <- paste0(snow_line, "; ",
                          snow$data$summary$processed_this_run[[1L]],
                          " daily grids processed")
    }
    lines <- c(lines, paste0(snow_line, "."))
  }
  if (is.list(stations) && length(stations$status) == 1L) {
    station_line <- paste0("Stations: ",
                           gsub("_", " ", tolower(stations$status)))
    if (length(stations$stations) == 1L && is.numeric(stations$stations) &&
        is.finite(stations$stations)) {
      station_line <- paste0(station_line, "; ", stations$stations,
                             " records",
                             if (length(stations$mapped) == 1L &&
                                 is.numeric(stations$mapped) &&
                                 is.finite(stations$mapped))
                               paste0(" (", stations$mapped, " mapped)") else "")
    }
    if (length(stations$pending) == 1L && is.numeric(stations$pending) &&
        is.finite(stations$pending) &&
        stations$pending > 0L)
      station_line <- paste0(station_line, "; ", stations$pending, " delayed")
    lines <- c(lines, paste0(station_line, "."))
    h <- stations$history
    if(is.data.frame(h)&&nrow(h)==1L&&all(c("status","stations","years","built","reused","seconds")%in%names(h)))
      lines <- c(lines,sprintf("Station history: %s; %d stations, %d annual chunks; %d rebuilt, %d reused; 0 extra observation requests (%ss).",
        h$status,h$stations,h$years,h$built,h$reused,h$seconds))
  }
  if (is.list(explorer) && all(c("days", "maps", "built", "reused") %in% names(explorer))) {
    lines <- c(lines, sprintf("Daily Explorer: %d days, %d maps; %d dates rebuilt, %d reused.",
      explorer$days, explorer$maps, explorer$built, explorer$reused))
  }
  if (is.list(weather) && !identical(weather$status,"DISABLED")) {
    lines <- c(lines, if (identical(weather$status,"ERROR"))
      "Weather maps: unavailable this run; core publishing continued." else
      sprintf("Weather maps: %d dates retained; %d built, %d reused, %d failed; %d pending. Latest: %s.",
        weather$days,weather$built,weather$reused,weather$failed,weather$pending,weather$latest))
    if(is.data.frame(weather$coverage) && nrow(weather$coverage)==1L) {
      coverage<-weather$coverage
      lines<-c(lines,sprintf("Weather coverage: %d/%d recent dates, %d/%d Explorer dates; %d wind overlays withheld, %d overlay statuses unknown.",
        coverage$recent_available,coverage$recent_expected,coverage$available_dates,
        coverage$explorer_dates,coverage$wind_withheld_dates,coverage$unknown_overlay_dates))
    }
    if(is.numeric(weather$retry_pending)&&length(weather$retry_pending)==1L&&is.finite(weather$retry_pending)&&weather$retry_pending>0)
      lines<-c(lines,sprintf("CORe retry queue: %d dates; retries resume on subsequent daily runs.",weather$retry_pending))
    means<-weather$period_means
    if(is.list(means)&&!identical(means$status,"DISABLED"))lines<-c(lines,
      if(identical(means$status,"ERROR"))"Weather means: unavailable this run; daily maps retained." else
        sprintf("Weather means (7/30 days): %d periods, %d maps; %d built, %d reused; %d deferred, %d unavailable (%s).",
          means$periods,means$maps,means$built,means$reused,means$deferred,means$unavailable,swc_publish_elapsed(means$seconds)))
  }
  if(is.list(wildfire)&&!identical(wildfire$status,"DISABLED"))lines<-c(lines,
    sprintf("Wildfire: %s through %s; %d requests, %d retries pending (%.1fs).",wildfire$status,wildfire$cutoff,wildfire$requests,wildfire$retry_pending,wildfire$seconds))
  if(is.list(streamflow)&&!identical(streamflow$status,"DISABLED"))lines<-c(lines,
    sprintf("Streamflow: %s; %d gauges through %s; %s requests (%.1fs).",streamflow$status,streamflow$gauges,streamflow$cutoff,streamflow$requests,streamflow$seconds))
  if(is.list(streamflow$flood_context)&&!identical(streamflow$flood_context$status,"DISABLED")){
    f<-streamflow$flood_context
    lines<-c(lines,sprintf("Flood context: %s; %d NOAA matches, %d threshold sites, %d impact sites; %d requests, %d references refreshed (%.1fs).",f$status,f$matched,f$thresholds,f$impacts,f$requests,f$reference_refreshes,f$seconds))
  }
  lines <- c(lines,swc_monthly_summary_line(monthly))
  if(is.list(nws_hazards)&&!identical(nws_hazards$status,"DISABLED"))lines<-c(lines,
    sprintf("NWS hazards: %s; %d events through %s; %d requests, %d refreshed, %d reused; %d stale, %d deferred; %d retries pending (%ss).",
      nws_hazards$status,nws_hazards$events,nws_hazards$cutoff,nws_hazards$requests,nws_hazards$refreshed,
      nws_hazards$reused,nws_hazards$stale,nws_hazards$deferred,nws_hazards$retry_pending,nws_hazards$seconds))
  if(is.list(storm_reports)&&!identical(storm_reports$status,"DISABLED"))lines<-c(lines,
    sprintf("Storm reports: %s; %d/%d dates available, %d reports; %d refreshed, %d reused; %d requests; %d stale, %d missing (%ss).",
      storm_reports$status,storm_reports$available,storm_reports$dates,storm_reports$reports,
      storm_reports$refreshed,storm_reports$reused,storm_reports$requests,storm_reports$stale,storm_reports$missing,storm_reports$seconds))
  if(is.list(interactive)&&length(interactive$status)==1L&&interactive$status %in% c("READY","REUSED")) lines <- c(lines,
    sprintf("Interactive Maps: %s; %d daily bundles through %s; %d current products (%d unavailable); monthly through %s.",
      tolower(interactive$status),interactive$daily_bundles,interactive$daily_through,interactive$current_products,
      interactive$current_unavailable,interactive$monthly_end))
  if (is.list(interactive) && !is.null(interactive$snow_status)) lines <- c(lines,
    if (interactive$snow_status %in% c("READY", "REUSED"))
      sprintf("Interactive Snow: %s; through %s; seven-day change %s.", tolower(interactive$snow_status),
        interactive$snow_date, if (isTRUE(interactive$snow_change_available)) "available" else "unavailable") else
      paste0("Interactive Snow: ", tolower(interactive$snow_status), "."))
  if (is.list(validation) &&
      all(c("current_passed", "current_total", "archive_passed",
            "archive_total") %in% names(validation))) {
    lines <- c(lines, sprintf(
      "Validated maps: %d/%d current, %d/%d historic passed.",
      validation$current_passed, validation$current_total,
      validation$archive_passed, validation$archive_total))
  }
  if (!identical(destination, swc_daily_publish_live_destination())) {
    lines <- c(lines, paste0("S3 destination: ", destination))
  } else if (identical(record$status[[1L]], "PUBLISHED")) {
    lines <- c(lines, "https://cales.arizona.edu/climate/watch/")
  }
  lines
}

swc_daily_publish_site_fingerprint <- function(site_dir = "site") {
  if (!file.exists(file.path(site_dir, "_quarto.yml"))) {
    stop("The Quarto site source directory is missing.", call. = FALSE)
  }
  root <- normalizePath(site_dir, winslash = "/", mustWork = TRUE)
  files <- list.files(site_dir, recursive = TRUE, full.names = TRUE,
                      all.files = TRUE, include.dirs = FALSE, no.. = TRUE)
  files <- normalizePath(files, winslash = "/", mustWork = TRUE)
  relative <- substring(files, nchar(root) + 2L)
  keep <- !grepl("^(_site|\\.quarto|_freeze)(/|$)", relative)
  files <- files[keep]
  relative <- relative[keep]
  if (!length(files)) stop("No Quarto site source files found.", call. = FALSE)
  order <- order(relative)
  hashes <- unname(tools::md5sum(files[order]))
  if (anyNA(hashes)) stop("Could not hash all site source files.", call. = FALSE)
  digest::digest(paste(relative[order], hashes, sep = "=", collapse = "\n"),
                 algo = "sha256")
}

swc_daily_publish_read_marker <- function(path) {
  if (!file.exists(path)) return(NULL)
  row <- tryCatch(utils::read.csv(path, stringsAsFactors = FALSE),
                  error = function(error) NULL)
  if (is.null(row) || nrow(row) != 1L ||
      !"site_fingerprint" %in% names(row) ||
      is.na(row$site_fingerprint[[1L]]) ||
      !nzchar(row$site_fingerprint[[1L]])) return(NULL)
  row$site_fingerprint[[1L]]
}

swc_daily_publish_write_marker <- function(path, fingerprint) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  row <- data.frame(
    site_fingerprint = fingerprint,
    synced_utc = format(Sys.time(), "%Y-%m-%d %H:%M:%S UTC", tz = "UTC"))
  temporary <- tempfile("daily-publish-", tmpdir = dirname(path),
                        fileext = ".csv")
  on.exit(unlink(temporary), add = TRUE)
  utils::write.csv(row, temporary, row.names = FALSE)
  if (!file.copy(temporary, path, overwrite = TRUE)) {
    stop("Could not save the successful site-sync marker.", call. = FALSE)
  }
  invisible(path)
}

swc_daily_publish_log <- function(row, path) {
  if (is.null(path)) return(invisible(NULL))
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  utils::write.table(row, path, sep = ",", row.names = FALSE,
                     col.names = !file.exists(path) || file.info(path)$size == 0,
                     append = file.exists(path) && file.info(path)$size > 0,
                     qmethod = "double")
  invisible(path)
}

swc_daily_publish_update_prism <- function() {
  variables <- c("SWC_UPDATE_PRISM", "SWC_FORCE_MAPS")
  previous <- Sys.getenv(variables, unset = NA_character_)
  on.exit({
    for (index in seq_along(variables)) {
      if (is.na(previous[[index]])) {
        Sys.unsetenv(variables[[index]])
      } else {
        do.call(Sys.setenv,
                setNames(list(previous[[index]]), variables[[index]]))
      }
    }
  }, add = TRUE)
  Sys.setenv(SWC_UPDATE_PRISM = "true", SWC_FORCE_MAPS = "false")
  environment <- new.env(parent = .GlobalEnv)
  sys.source(file.path("R", "update-data.R"), envir = environment)
  result <- environment$swc_update_result
  if (!is.list(result) || !is.data.frame(result$summary) ||
      nrow(result$summary) != 1L) {
    stop("PRISM update did not return a valid summary.", call. = FALSE)
  }
  result
}

swc_daily_publish_update_snow <- function(today = Sys.Date()) {
  source(file.path("scripts", "load-snodas-current-site.R"))
  # Reset a prior water-year page before a network request can fail.
  update_snodas_current_site(data.frame(
    date = as.Date(character()), processed = logical()), today = today)
  data <- run_snodas_daily_update(today = today)
  maps <- update_snodas_current_site(data$plan, today = today)
  list(data = data, maps = maps)
}

swc_daily_publish_station_context <- function() {
  context <- new.env(parent = .GlobalEnv)
  for (path in c("R/config.R", "R/acis-station-inventory.R",
                 "R/acis-station-daily-pilot.R", "R/map-southwest.R",
                 "R/acis-station-current-prototype.R",
                 "R/acis-station-explorer-prototype.R",
                 "R/acis-station-cumulative-pilot.R",
                 "R/acis-station-seasonal-pilot.R",
                 "R/acis-station-explorer-update-pilot.R",
                 "R/acis-station-publication-audit.R",
                 "R/acis-station-site.R"))
    # source() supplies the current filename for modules that load siblings.
    # Keep all station definitions isolated in the same private environment.
    source(path, local = context)
  context
}

swc_daily_publish_update_stations <- function(today = Sys.Date()) {
  context<-swc_timing_run("station.load_modules","station-input",swc_daily_publish_station_context())
  context$run_swc_station_beta_update(today = today)
}

swc_daily_publish_update_explorer <- function() {
  source(file.path("scripts", "load-daily-explorer.R"))
  stage_daily_explorer_site()
}

swc_daily_publish_disable_weather_means <- function(explorer_dir=file.path("site","daily-explorer")) {
  path<-file.path(explorer_dir,"daily-data.json")
  if(file.exists(path)) {
    payload<-jsonlite::read_json(path)
    if(isTRUE(payload$circulation_period_means_enabled)) {
      payload$circulation_period_means_enabled<-FALSE
      jsonlite::write_json(payload,path,auto_unbox=TRUE,digits=NA)
    }
  }
  invisible(NULL)
}

swc_daily_publish_update_weather_means <- function(explorer_dir=file.path("site","daily-explorer"),builder=NULL,
    report_dir=file.path("data","processed","weather-period-means")) {
  if(!tolower(Sys.getenv("SWC_WEATHER_PERIOD_MEANS","false"))%in%c("true","1","yes")) {
    swc_daily_publish_disable_weather_means(explorer_dir)
    return(list(status="DISABLED"))
  }
  tryCatch({
    cap<-suppressWarnings(as.numeric(Sys.getenv("SWC_WEATHER_MEANS_MAX_NEW_DATES","3")))
    if(length(cap)!=1L||is.na(cap)||!cap%in%0:30)stop("SWC_WEATHER_MEANS_MAX_NEW_DATES must be 0-30.")
    if(is.null(builder)){source(file.path("scripts","load-weather-period-archive.R"));builder<-build_weather_period_archive}
    result<-builder(explorer_dir=explorer_dir,output_dir=report_dir,max_new_end_dates=cap)
    counts<-c("periods","maps","built","reused","deferred","unavailable","requests","seconds")
    if(!is.data.frame(result)||nrow(result)!=1L||!all(vapply(counts,function(n)is.numeric(result[[n]])&&
        length(result[[n]])==1L&&is.finite(result[[n]])&&result[[n]]>=0,logical(1)))||result$requests!=0L)
      stop("Weather means returned an invalid cached-build summary.")
    retry_pending<-if(is.numeric(result$retry_endpoints)&&length(result$retry_endpoints)==1L)result$retry_endpoints else 0L
    status<-if(result$deferred>0||result$unavailable>0||result$periods==0||retry_pending>0)"PARTIAL" else "READY"
    dir.create(report_dir,recursive=TRUE,showWarnings=FALSE)
    utils::write.csv(cbind(data.frame(status=status,note=""),result),file.path(report_dir,"workflow-status.csv"),row.names=FALSE)
    c(list(status=status),as.list(result))
  },error=function(e) {
    swc_daily_publish_disable_weather_means(explorer_dir)
    dir.create(report_dir,recursive=TRUE,showWarnings=FALSE)
    utils::write.csv(data.frame(status="ERROR",note=conditionMessage(e)),file.path(report_dir,"workflow-status.csv"),row.names=FALSE)
    list(status="ERROR",error=conditionMessage(e))
  })
}

swc_daily_publish_update_weather <- function(today=Sys.Date(),daily_builder=NULL,means_builder=NULL,
    explorer_dir=file.path("site","daily-explorer"),means_report_dir=file.path("data","processed","weather-period-means")) {
  if (!tolower(Sys.getenv("SWC_WEATHER_MAPS","false")) %in% c("true","1","yes")) {
    path <- file.path(explorer_dir,"daily-data.json")
    if (file.exists(path)) {
      payload <- jsonlite::read_json(path)
      if (isTRUE(payload$circulation_enabled)||isTRUE(payload$circulation_period_means_enabled)) {
        payload$circulation_enabled <- FALSE
        payload$circulation_period_means_enabled<-FALSE
        jsonlite::write_json(payload,path,auto_unbox=TRUE,digits=NA)
      }
    }
    return(list(status="DISABLED"))
  }
  if(is.null(daily_builder)){source(file.path("scripts","load-weather-circulation-archive.R"));daily_builder<-update_weather_circulation_archive}
  daily_args<-list(today=today,explorer_dir=explorer_dir)
  if("dependency_path"%in%names(formals(daily_builder)))daily_args$dependency_path<-
    if(tolower(Sys.getenv("SWC_WEATHER_PERIOD_MEANS","false"))%in%c("true","1","yes"))file.path(means_report_dir,"needed-dates.csv") else ""
  result<-do.call(daily_builder,daily_args)
  if(is.list(result)&&result$status%in%c("READY","PARTIAL")) {
    result$period_means<-swc_daily_publish_update_weather_means(explorer_dir,builder=means_builder,report_dir=means_report_dir)
  } else swc_daily_publish_disable_weather_means(explorer_dir)
  result
}

swc_daily_publish_weather_expected <- function(source_dir=file.path("site","daily-explorer")) {
  payload<-tryCatch(jsonlite::read_json(file.path(source_dir,"daily-data.json")),error=function(e) NULL)
  isTRUE(payload$circulation_enabled) || tolower(Sys.getenv("SWC_WEATHER_MAPS","false")) %in% c("true","1","yes")
}

swc_daily_publish_validate_weather <- function(output_dir,source_dir=file.path("site","daily-explorer"),
    expected_enabled=NULL,report_dir=NULL) {
  directory <- file.path(output_dir,"daily-explorer")
  payload <- jsonlite::read_json(file.path(directory,"daily-data.json"))
  if(is.null(expected_enabled)) expected_enabled<-swc_daily_publish_weather_expected(source_dir) ||
    isTRUE(payload$circulation_enabled)
  if (!expected_enabled && !isTRUE(payload$circulation_enabled)) return(invisible(TRUE))
  adapter <- file.path("R","weather-circulation-archive.R")
  if (!file.exists(adapter) && file.exists(file.path("..","..",adapter))) adapter <- file.path("..","..",adapter)
  if (!file.exists(adapter) && exists("project_root",inherits=TRUE)) adapter <- file.path(get("project_root",inherits=TRUE),adapter)
  report<-NULL
  okay <- tryCatch({
    source(file.path(dirname(adapter),"weather-publication-audit.R"),local=TRUE)
    report<-audit_weather_publication(source_dir=source_dir,rendered_dir=directory,
      require_enabled=expected_enabled,report_dir=report_dir)
    !identical(report$summary$status,"FAIL")
  },error=function(e) FALSE)
  if (!okay) {
    # Quarantine only the optional panel, not the successfully validated PRISM
    # page. The source archive remains available for repair on the next run.
    payload$circulation_enabled <- FALSE
    jsonlite::write_json(payload,file.path(directory,"daily-data.json"),auto_unbox=TRUE,digits=NA)
    if(is.list(report)) {
      report$summary$quarantined<-TRUE
      report$summary$rendered_enabled<-FALSE
      if(!is.null(report_dir)) utils::write.csv(report$summary,
        file.path(report_dir,"summary.csv"),row.names=FALSE)
    }
    warning("Rendered weather assets failed validation; weather panel disabled for this publication. Core maps remain available.",call.=FALSE)
  }
  attr(okay,"weather_report")<-if(is.list(report)) report$summary else NULL
  invisible(okay)
}

swc_daily_publish_validate_explorer <- function(output_dir,
    source_dir = file.path("site", "daily-explorer")) {
  adapter <- file.path("R", "daily-explorer-site.R")
  if (!file.exists(adapter) && file.exists(file.path("..", "..", adapter)))
    adapter <- file.path("..", "..", adapter)
  if (!file.exists(adapter) && exists("project_root", inherits = TRUE))
    adapter <- file.path(get("project_root", inherits = TRUE), adapter)
  source(adapter, local = TRUE)
  checked <- validate_daily_explorer_assets(file.path(output_dir, "daily-explorer"))
  page <- file.path(output_dir, "pages", "daily-explorer.html")
  entry<-if(tolower(Sys.getenv("SWC_DAILY_CONNECTED"))=="true")"../daily-explorer/connected/index.html?embedded=1"else"../daily-explorer/index.html?embedded=1"
  if (!file.exists(page) || !grepl(entry,
      paste(readLines(page, warn = FALSE), collapse = "\n"), fixed = TRUE))
    stop("Rendered Daily Explorer page is missing or unlinked; S3 sync stopped.")
  # Ensure Quarto copied the newly staged payload, rather than an older render.
  staged <- file.path(source_dir, "daily-data.json")
  rendered <- file.path(output_dir, "daily-explorer", "daily-data.json")
  if (!file.exists(staged) || !identical(unname(tools::md5sum(staged)), unname(tools::md5sum(rendered))))
    stop("Rendered Daily Explorer payload is stale; S3 sync stopped.")
  relative <- c("index.html", "explorer.js", "explorer.css", checked$images,
    if(length(checked$weather_mean_images))c("circulation-means-manifest.json",checked$weather_mean_images),
    swc_cache_validate_app(file.path(output_dir,"daily-explorer")))
  source_paths <- file.path(source_dir, relative)
  rendered_paths <- file.path(output_dir, "daily-explorer", relative)
  if (!all(file.exists(source_paths)) || !identical(unname(tools::md5sum(source_paths)),
      unname(tools::md5sum(rendered_paths))))
    stop("Rendered Daily Explorer assets are stale; S3 sync stopped.")
  invisible(checked)
}

swc_daily_publish_validate_stations <- function(output_dir) {
  page <- file.path(output_dir, "pages", "station-conditions.html")
  station_dir <- file.path(output_dir, "stations")
  needed <- c(page, file.path(station_dir, c(
    "index.html", "explorer.js", "explorer.css", "leaflet.js",
    "leaflet.css", "station-explorer-data.csv")))
  if (!all(file.exists(needed)) || any(file.info(needed)$size <= 0))
    stop("Rendered station page or its resources are missing; S3 sync stopped.",
         call. = FALSE)
  html <- paste(readLines(page, warn = FALSE), collapse = "\n")
  if (!grepl("../stations/index.html?embedded=1", html, fixed = TRUE))
    stop("Rendered station page does not link its explorer; S3 sync stopped.",
         call. = FALSE)
  rows <- utils::read.csv(file.path(station_dir, "station-explorer-data.csv"),
                          stringsAsFactors = FALSE)
  if (!nrow(rows) || !all(c("uid", "as_of") %in% names(rows)) ||
      length(unique(rows$as_of)) != 1L ||
      is.na(as.Date(rows$as_of[[1L]])))
    stop("Rendered station data are invalid; S3 sync stopped.", call. = FALSE)
  details <- file.path(station_dir, "station-details",
                       paste0(unique(rows$uid), ".json"))
  if (!all(file.exists(details)) || any(file.info(details)$size <= 0))
    stop("Rendered station details are missing; S3 sync stopped.",
         call. = FALSE)
  explorer_js <- paste(readLines(file.path(station_dir, "explorer.js"), warn = FALSE), collapse = "\n")
  chart_assets <- c(
    if(grepl("SWCStationMonthlyClimatology",explorer_js,fixed=TRUE)) c("monthly-climatology.js","monthly-climatology.css"),
    if(grepl("SWCStationChartTools",explorer_js,fixed=TRUE)) "station-chart-tools.js",
    if(grepl("SWCStationTemperatureNormals",explorer_js,fixed=TRUE))
      c("temperature-normals.js","temperature-normals.css"))
  chart_paths <- file.path(station_dir,chart_assets)
  if(length(chart_paths) && (!all(file.exists(chart_paths)) || any(file.info(chart_paths)$size<=0)))
    stop("Rendered station chart assets are missing; S3 sync stopped.",call.=FALSE)
  if(grepl("SWCStationMonthlyClimatology",explorer_js,fixed=TRUE))for(path in details) {
    detail<-jsonlite::read_json(path,simplifyVector=TRUE)
    validate_acis_station_monthly_detail(detail,sub("\\.json$","",basename(path)),rows$as_of[[1L]])
  }
  if(grepl("SWCStationMonthlyClimatology",explorer_js,fixed=TRUE)) {
    station_html<-paste(readLines(file.path(station_dir,"index.html"),warn=FALSE),collapse="\n")
    if(!grepl('src="monthly-climatology(\\.swc-[a-f0-9]{16})?\\.js"',station_html)||
       !grepl('href="monthly-climatology(\\.swc-[a-f0-9]{16})?\\.css"',station_html))
      stop("Rendered station page does not link monthly climatology assets; S3 sync stopped.",call.=FALSE)
  }
  swc_cache_validate_app(station_dir)
  station_history_html <- paste(readLines(file.path(station_dir,"index.html"),warn=FALSE),collapse="\n")
  if (grepl('src="station-history-tabs(\\.swc-[a-f0-9]{16})?\\.js"',station_history_html)) {
    history_context <- new.env(parent=environment())
    sys.source(file.path("R","station-history-integration.R"),envir=history_context)
    history_context$validate_station_history_integration(station_dir)
    swc_cache_validate_app(file.path(station_dir,"custom-history"))
  }
  if (grepl("cumulative/index.html", explorer_js, fixed = TRUE)) {
    context <- new.env(parent = environment())
    if (!exists("validate_acis_station_cumulative_site", mode = "function"))
      sys.source(file.path("R", "acis-station-cumulative-pilot.R"), envir = context)
    get("validate_acis_station_cumulative_site", envir = context)(file.path(station_dir, "cumulative"),
      unique(rows$uid), rows$as_of[[1L]])
  }
  if (grepl("seasonal/index.html", explorer_js, fixed = TRUE)) {
    context <- new.env(parent=environment())
    sys.source(file.path("R","acis-station-seasonal-pilot.R"),envir=context)
    context$validate_station_seasonal_integration(station_dir)
  }
  invisible(TRUE)
}

swc_daily_publish_validate_snow <- function(
    output_dir,
    page_source = file.path("site", "pages", "current-snow.qmd")) {
  rendered <- file.path(output_dir, "pages", "current-snow.html")
  if (!file.exists(page_source) || !file.exists(rendered)) {
    stop("Rendered Current Snow page is missing; S3 sync stopped.",
         call. = FALSE)
  }
  source_text <- paste(readLines(page_source, warn = FALSE), collapse = "\n")
  html <- paste(readLines(rendered, warn = FALSE), collapse = "\n")
  filenames <- c("swe-observed.png", "swe-departure.png", "swe-percent-median.png")
  change_available <- grepl("swe-change-7day.png", source_text, fixed = TRUE)
  if (change_available) filenames <- c(filenames, "swe-change-7day.png")
  references <- paste0("../maps/generated/snodas/current/", filenames)
  if (all(vapply(filenames, grepl, logical(1), x = source_text,
                 fixed = TRUE))) {
    paths <- file.path(output_dir, "maps", "generated", "snodas",
                       "current", filenames)
    if (!all(file.exists(paths)) || any(file.info(paths)$size <= 0) ||
        !all(vapply(paste0("](", references), grepl, logical(1),
                    x = source_text, fixed = TRUE)) ||
        !all(vapply(paste0('src="', references, '"'), grepl, logical(1),
                    x = html, fixed = TRUE)) ||
        !all(vapply(paste0('href="', references, '"'), grepl, logical(1),
                    x = html, fixed = TRUE))) {
      stop("Rendered Current Snow images are missing or unlinked; S3 sync stopped.",
           call. = FALSE)
    }
    date_line <- grep("Latest map date:",
                      readLines(page_source, warn = FALSE),
                      value = TRUE, fixed = TRUE)
    if (length(date_line) != 1L) {
      stop("Current Snow map date is missing; S3 sync stopped.",
           call. = FALSE)
    }
    date_label <- sub("^.*Latest map date: ([^*]+)\\*\\*.*$", "\\1",
                      date_line)
    if (!grepl(date_label, html, fixed = TRUE)) {
      stop("Rendered Current Snow date is stale; S3 sync stopped.",
           call. = FALSE)
    }
    map_date <- as.Date(date_label, format = "%B %d, %Y")
    endpoints <- paste(map_date - 7L, "to", map_date)
    if (is.na(map_date) || !grepl(endpoints, source_text, fixed = TRUE) ||
        !grepl(endpoints, html, fixed = TRUE)) {
      stop("Rendered Current Snow comparison dates are stale; S3 sync stopped.", call. = FALSE)
    }
    if (!change_available &&
        (!grepl("Seven-day SWE change unavailable", source_text, fixed = TRUE) ||
         !grepl("Seven-day SWE change unavailable", html, fixed = TRUE) ||
         grepl("swe-change-7day.png", html, fixed = TRUE))) {
      stop("Rendered Current Snow seven-day availability is stale; S3 sync stopped.", call. = FALSE)
    }
  } else if (!grepl("waiting for a listed", source_text, fixed = TRUE) ||
             !grepl("waiting for a listed", html, fixed = TRUE)) {
    stop("Current Snow page is neither a verified map nor a waiting page; S3 sync stopped.",
         call. = FALSE)
  }
  invisible(TRUE)
}

swc_daily_publish_sync <- function(
    dry_run = FALSE, destination = swc_daily_publish_destination()) {
  source(swc_daily_publish_deploy_script(), local = TRUE)
  weather_valid <- TRUE
  weather_report <- NULL
  weather_expected <- swc_daily_publish_weather_expected()
  result <- deploy_swc_site(
    destination = swc_daily_publish_destination(destination),
    region = "us-west-2", dry_run = dry_run, delete = FALSE,
    render = TRUE, extra_validation = function(output_dir) {
      if(tolower(Sys.getenv("SWC_STORM_REPORTS"))=="true") {
        source("R/storm-reports-daily.R",local=TRUE)
        validate_storm_reports_daily(output_dir)
      }
      swc_daily_publish_validate_snow(output_dir)
      swc_daily_publish_validate_stations(output_dir)
      swc_daily_publish_validate_explorer(output_dir)
      assessment <- swc_daily_publish_validate_weather(output_dir,expected_enabled=weather_expected,
        report_dir=file.path("data","diagnostics","weather-publication-status"))
      weather_valid <<- isTRUE(assessment)
      weather_report <<- attr(assessment,"weather_report")
      if(tolower(Sys.getenv("SWC_NWS_HAZARDS"))=="true") {
        source("R/nws-hazards-daily.R",local=TRUE)
        validate_nws_hazards_daily(output_dir)
      }
    })
  if (is.list(result)) result$weather_validation <- weather_valid
  if (is.list(result)) result$weather_report <- weather_report
  result
}

swc_daily_publish_update_interactive <- function(today=Sys.Date(),enabled=file.exists("site/pages/interactive-maps.qmd"),
    .run=function() {
      rscript <- file.path(R.home("bin"),if(.Platform$OS.type=="windows")"Rscript.exe" else "Rscript")
      for(script in c("scripts/build-map-product-site.R","scripts/stage-cached-prism-monthly-site.R","scripts/stage-cached-interactive-map-site.R")) {
        status <- system2(rscript,shQuote(script))
        if(status!=0L) stop("Interactive Maps preparation failed: ",script)
      }
      as.list(read.csv("data/diagnostics/interactive-map-pilot/workflow-status.csv",stringsAsFactors=FALSE)[1,,drop=FALSE])
    }) {
  if(!isTRUE(enabled)) return(list(status="DISABLED"))
  result <- .run()
  if(!is.list(result)||length(result$status)!=1L||!result$status %in% c("READY","REUSED")) stop("Interactive Maps refresh returned an invalid result.")
  result
}

swc_daily_publish_update_storm_reports <- function(today=Sys.Date()) {
  if(tolower(Sys.getenv("SWC_STORM_REPORTS"))!="true")return(list(status="DISABLED"))
  source("R/storm-reports-daily.R",local=TRUE)
  prepare_storm_reports_daily(download=TRUE)
}

swc_daily_publish_update_nws_hazards <- function(today=Sys.Date()) {
  if(tolower(Sys.getenv("SWC_NWS_HAZARDS"))!="true")return(list(status="DISABLED"))
  source("R/nws-hazards-daily.R",local=TRUE)
  prepare_nws_hazards_daily(download=TRUE)
}

run_swc_daily_publish <- function(
    today = Sys.Date(), dry_run = TRUE, force_publish = FALSE,
    destination = swc_daily_publish_destination(),
    marker_path = swc_daily_publish_marker_path(destination),
    log_path = file.path("data", "diagnostics", "daily-publish",
                         "runs.csv"),
    prism_update = swc_daily_publish_update_prism,
    snow_update = swc_daily_publish_update_snow,
    station_update = swc_daily_publish_update_stations,
    site_fingerprint = swc_daily_publish_site_fingerprint,
    publish = NULL,
    notify = swc_ntfy_notify,
    explorer_update = swc_daily_publish_update_explorer,
    weather_update = swc_daily_publish_update_weather,
    monthly_update = swc_daily_publish_update_monthly,
    interactive_update = swc_daily_publish_update_interactive,
    storm_reports_update = swc_daily_publish_update_storm_reports,
    nws_hazards_update = swc_daily_publish_update_nws_hazards,
    streamflow_update = function(today) {
      if(!identical(tolower(Sys.getenv("SWC_STREAMFLOW")),"true")){
        if(identical(tolower(Sys.getenv("SWC_STREAMFLOW_FLOOD")),"true"))stop("Flood context requires Streamflow.")
        return(list(status="DISABLED"))
      }
      source("R/streamflow-daily.R",local=TRUE);update_streamflow_daily(today)
    },
    wildfire_update = function(today) {
      if(!identical(tolower(Sys.getenv("SWC_WILDFIRE")),"true"))return(list(status="DISABLED"))
      source("R/wildfire-daily.R",local=TRUE);update_wildfire_daily(today)
    }) {
  if (!is.logical(dry_run) || length(dry_run) != 1L || is.na(dry_run) ||
      !is.logical(force_publish) || length(force_publish) != 1L ||
      is.na(force_publish)) {
    stop("`dry_run` and `force_publish` must be TRUE or FALSE.", call. = FALSE)
  }
  destination <- swc_daily_publish_destination(destination)
  if(tolower(Sys.getenv("SWC_DAILY_CONNECTED"))=="true") {
    source("R/daily-explorer-connected-publication.R",local=TRUE)
    connected_publication_guard(destination)
  }
  if(tolower(Sys.getenv("SWC_DAILY_WY2025_STAGING"))=="true") {
    source("R/daily-explorer-wy2025-staging.R",local=TRUE)
    wy2025_staging_guard(destination)
  }
  if(tolower(Sys.getenv("SWC_DAILY_ARCHIVE_STAGING"))=="true") {
    source("R/daily-explorer-archive-staging.R",local=TRUE)
    daily_archive_staging_guard(destination)
  }
  if (is.null(publish)) {
    publish <- function(dry_run) swc_daily_publish_sync(dry_run, destination)
  }
  today <- as.Date(today)
  if (length(today) != 1L || is.na(today)) {
    stop("Expected one run date.", call. = FALSE)
  }
  started <- Sys.time()
  timing_context <- swc_timing_context("daily")
  on.exit(swc_timing_restore(timing_context), add=TRUE)
  record <- data.frame(
    run_id = paste0(format(started, "%Y%m%dT%H%M%SZ", tz = "UTC"),
                    "-", Sys.getpid()),
    run_date = as.character(today), status = "FAILED",
    prism_data_changed = NA, snow_status = NA_character_,
    snow_date = NA_character_, snow_error = NA_character_,
    site_changed = NA, published = FALSE, error = NA_character_,
    elapsed_seconds = NA_real_, stringsAsFactors = FALSE)
  on.exit({
    record$elapsed_seconds <- round(as.numeric(difftime(
      Sys.time(), started, units = "secs")), 3)
    swc_daily_publish_log(record, log_path)
  }, add = TRUE)
  send <- function(event, message) {
    if (!dry_run) swc_ntfy_send_safe(event, message, notify = notify)
    invisible(NULL)
  }
  prism <- snow <- stations <- explorer <- weather <- monthly <- interactive <- publication <- storm_reports <- nws_hazards <- streamflow <- wildfire <- NULL
  finish <- function(event, failed_stage = NULL) {
    record$elapsed_seconds <<- round(as.numeric(difftime(
      Sys.time(), started, units = "secs")), 3)
    lines <- swc_daily_publish_summary_lines(
      record, prism, snow, stations,
      if (is.list(publication)) publication$validation else NULL,
      failed_stage = failed_stage, destination = destination, explorer = explorer, weather = weather, monthly = monthly, interactive = interactive,storm_reports=storm_reports,nws_hazards=nws_hazards,streamflow=streamflow,wildfire=wildfire)
    message(paste(lines, collapse = "\n"))
    if (!is.null(event)) send(event, paste(lines, collapse = "\n"))
    lines
  }
  stage <- "PRISM update"
  tryCatch({
    send("started", paste0("Daily update started for ", today, ".",
                            if (!identical(destination,
                                           swc_daily_publish_live_destination()))
                              paste0(" Destination: ", destination) else ""))
    prism <- swc_timing_run("PRISM update","daily-component",prism_update())
    if (!is.list(prism) || !is.data.frame(prism$summary) ||
        nrow(prism$summary) != 1L ||
        !"data_changed" %in% names(prism$summary)) {
      stop("PRISM update returned an invalid summary.", call. = FALSE)
    }
    record$prism_data_changed <- isTRUE(prism$summary$data_changed[[1L]])
    send("progress", paste0("PRISM update complete: ",
                            if (record$prism_data_changed) "new or revised data"
                            else "no data change", "."))
    stage <- "Daily Explorer update"
    explorer <- swc_timing_run("Daily Explorer update","daily-component",explorer_update())
    if (!is.list(explorer) || !identical(explorer$status, "STAGED"))
      stop("Daily Explorer did not return a staged result; publication stopped.")
    stage <- "optional weather maps"
    weather <- tryCatch(swc_timing_run("Weather update","daily-component",weather_update(today)),error=function(error) {
      if (exists("disable_weather_circulation",mode="function"))
        try(disable_weather_circulation(),silent=TRUE)
      list(status="ERROR",error=conditionMessage(error))
    })
    if (!is.list(weather) || length(weather$status)!=1L || is.na(weather$status) ||
        !weather$status %in% c("DISABLED","READY","PARTIAL","ERROR"))
      weather <- list(status="ERROR",error="Invalid weather update status.")
    if (weather$status %in% c("READY","PARTIAL")) {
      counts <- c("days","built","reused","failed","pending")
      valid_counts <- all(vapply(counts,function(name) is.numeric(weather[[name]]) &&
        length(weather[[name]])==1L && is.finite(weather[[name]]) && weather[[name]]>=0,logical(1)))
      if (!valid_counts || length(weather$latest)!=1L)
        weather <- list(status="ERROR",error="Invalid weather update summary.")
    }
    if (identical(weather$status,"ERROR") && exists("disable_weather_circulation",mode="function"))
      try(disable_weather_circulation(),silent=TRUE)
    if (weather$status %in% c("ERROR","PARTIAL"))
      send("warning","Weather maps are incomplete or unavailable; core publishing will continue. See the weather archive report.")
    if(is.list(weather$period_means)&&identical(weather$period_means$status,"ERROR"))
      send("warning","Weather period means failed; their selector is disabled for this run. Daily weather and core publishing continue.")
    else if(is.list(weather$period_means)&&identical(weather$period_means$status,"PARTIAL"))
      send("progress",sprintf("Weather means: %d complete periods; %d deferred, %d unavailable. See the cached-input build report.",
        weather$period_means$periods,weather$period_means$deferred,weather$period_means$unavailable))
    if (weather$status %in% c("READY","PARTIAL") && !is.null(weather$lag_days) &&
        length(weather$lag_days)==1L && !is.na(weather$lag_days) && weather$lag_days>3L)
      send("warning",paste0("Latest retained weather maps are ",weather$lag_days,
        " days old. Core publishing will continue; check source freshness and backfill status."))
    stage <- "storm report update"
    storm_reports <- swc_timing_run("Storm report update","daily-component",storm_reports_update(today))
    if(!is.list(storm_reports)||length(storm_reports$status)!=1L||
      !storm_reports$status%in%c("DISABLED","READY","PARTIAL","UNAVAILABLE"))stop("Invalid storm report update result.")
    if(storm_reports$status%in%c("PARTIAL","UNAVAILABLE"))send("warning","Storm reports have stale or missing dates; verified cached data and explicit unavailable notices will be published. Retries resume next run.")
    stage <- "NWS hazard update"
    nws_hazards <- swc_timing_run("NWS hazard update","daily-component",nws_hazards_update(today))
    if(!is.list(nws_hazards)||length(nws_hazards$status)!=1L||
      !nws_hazards$status%in%c("DISABLED","READY","PARTIAL","UNAVAILABLE"))stop("Invalid NWS hazard update result.")
    if(nws_hazards$status%in%c("PARTIAL","UNAVAILABLE"))send("warning","NWS hazard archives have stale or missing windows; coverage notices are shown and automatic retries resume next run.")
    stage <- "Streamflow update"
    streamflow <- swc_timing_run("Streamflow and flood update","daily-component",streamflow_update(today))
    if(!is.list(streamflow)||!streamflow$status%in%c("DISABLED","READY","PARTIAL","UNAVAILABLE"))stop("Invalid Streamflow update result.")
    if(streamflow$status%in%c("PARTIAL","UNAVAILABLE"))send("warning","Streamflow refresh incomplete; verified observations retain their dates. Automatic retries resume next run.")
    if(is.list(streamflow$flood_context)&&streamflow$flood_context$status%in%c("PARTIAL","UNAVAILABLE"))send("warning","NOAA flood context is incomplete. Retained references and observations remain dated; automatic retries resume next run.")
    stage <- "wildfire update"
    wildfire <- swc_timing_run("Wildfire update","daily-component",wildfire_update(today))
    if(!is.list(wildfire)||!wildfire$status%in%c("DISABLED","READY","PARTIAL","UNAVAILABLE"))stop("Invalid wildfire update result.")
    if(wildfire$status=="UNAVAILABLE")stop("No verified wildfire snapshot; publication stopped.")
    if(wildfire$status=="PARTIAL")send("warning","Wildfire refresh incomplete; verified dates and coverage notices remain explicit. Automatic retries resume next run.")
    stage <- "SNODAS update"
    snow <- tryCatch(swc_timing_run("Snow update","daily-component",snow_update(today)), error = function(error) {
      list(maps = list(status = "ERROR"), error = conditionMessage(error))
    })
    if (!is.list(snow) || !is.list(snow$maps) ||
        length(snow$maps$status) != 1L) {
      stop("SNODAS update returned an invalid status.", call. = FALSE)
    }
    record$snow_status <- as.character(snow$maps$status)
    if (!is.null(snow$maps$date) && !is.na(snow$maps$date)) {
      record$snow_date <- as.character(snow$maps$date)
    }
    if (!is.null(snow$error)) record$snow_error <- snow$error
    if (identical(record$snow_status, "ERROR")) {
      warning("SNODAS update failed; retaining the last verified snow page: ",
              record$snow_error, call. = FALSE)
      send("warning", "SNODAS update failed. The last verified snow page will be retained.")
    } else if (identical(record$snow_status, "HELD")) {
      message("SNODAS quality gate held the new map; retaining the last verified snow page.")
      send("warning", "SNODAS quality gate held the new map. The last verified snow page will be retained.")
    }
    stage <- "station update"
    stations <- tryCatch(swc_timing_run("Station update","daily-component",station_update(today)), error = function(error)
      list(status = "ERROR", error = conditionMessage(error)))
    if (!is.list(stations) || length(stations$status) != 1L ||
        is.na(stations$status))
      stop("Station update returned an invalid status.", call. = FALSE)
    if (identical(stations$status, "ERROR")) {
      warning("Station update failed; retaining the last verified station page: ",
              stations$error, call. = FALSE)
      send("warning", "Station update failed. The last verified station page will be retained.")
    } else if (identical(stations$status, "UPDATED_WITH_STALE_STATIONS")) {
      send("warning", paste0("Station page updated with ", stations$pending,
                             " delayed station caches; see the station update log."))
    }
    stage <- "monthly climate update"
    monthly <- swc_timing_run("Monthly Climate update","daily-component",monthly_update(today))
    if(!is.list(monthly)||length(monthly$status)!=1L||is.na(monthly$status)) stop("Monthly update returned an invalid result.")
    if(!identical(monthly$status,"DISABLED")) {
      if(isTRUE(monthly$needs_attention)) send("warning",swc_monthly_summary_line(monthly))
      if(!isTRUE(monthly$publication_ready)) stop("Monthly Climate has no verified retained release; publication stopped.")
      if(identical(monthly$status,"COMPLETE")) send("progress",swc_monthly_summary_line(monthly))
    }
    send("progress", paste0(
      "Data checks complete. PRISM: ",
      if (record$prism_data_changed) "changed" else "unchanged",
      "; SNODAS: ", record$snow_status,
      "; stations: ", stations$status, "."))
    stage <- "interactive viewer update"
    interactive <- swc_timing_run("Interactive Maps preparation","daily-component",interactive_update(today))
    if(!is.list(interactive)||length(interactive$status)!=1L||!interactive$status %in% c("READY","REUSED","DISABLED"))
      stop("Interactive Maps refresh failed; publication stopped.")
    stage <- "site publication"
    previous <- swc_daily_publish_read_marker(marker_path)
    synopsis_due<-FALSE
    if(identical(tolower(Sys.getenv("SWC_SYNOPSIS_IMPACTS","false")),"true")) {
      synopsis_context<-new.env(parent=globalenv())
      source(file.path(dirname(swc_daily_publish_deploy_script()),"..","R","conditions-synopsis-impacts-daily.R"),local=synopsis_context)
      synopsis_due<-synopsis_context$synopsis_daily_due(destination,today)
    }
    home_impacts_due<-FALSE
    if(tolower(Sys.getenv("SWC_HOME_IMPACTS"))=="true") {
      home_context<-new.env(parent=globalenv())
      source(file.path(dirname(swc_daily_publish_deploy_script()),"..","R","home-impact-daily.R"),local=home_context)
      home_impacts_due<-home_context$home_daily_due(destination,today)
    }
    regional_precipitation_due<-FALSE
    if(tolower(Sys.getenv("SWC_REGIONAL_PRECIPITATION"))=="true") {
      regional_context<-new.env(parent=globalenv())
      source(file.path(dirname(swc_daily_publish_deploy_script()),"..","R","regional-precipitation-daily.R"),local=regional_context)
      regional_precipitation_due<-regional_context$regional_daily_due(destination,today)
    }
    publication_required <- isTRUE(force_publish) || isTRUE(synopsis_due) || isTRUE(home_impacts_due) || isTRUE(regional_precipitation_due) ||
      (is.list(wildfire) && wildfire$status %in% c("READY","PARTIAL")) ||
      (is.list(streamflow) && streamflow$status %in% c("READY","PARTIAL")) || is.null(previous)
    if (publication_required) {
      # The comparison cannot change the decision. Keep publication validators
      # and the fresh post-render fingerprint used for the success marker.
      message("Pre-publication fingerprint skipped: publication already required.")
      changed <- TRUE
    } else {
      current <- swc_timing_run("Fingerprint source site","fingerprint",site_fingerprint())
      changed <- !identical(current, previous)
    }
    record$site_changed <- changed
    if (!changed) {
      record$status <- "SKIPPED_UNCHANGED"
      message("Site source is unchanged since the last successful sync; upload skipped.")
      lines <- finish("success")
      return(invisible(list(status = record$status, prism = prism,
                            snow = snow, stations = stations, explorer = explorer, weather = weather, monthly = monthly, interactive = interactive,storm_reports=storm_reports,nws_hazards=nws_hazards,streamflow=streamflow,wildfire=wildfire,
                            destination = destination,
                            published = FALSE,
                            elapsed_seconds = record$elapsed_seconds,
                            summary_lines = lines)))
    }
    send("progress", "Rendering and validating the site, then syncing it to S3.")
    publication <- swc_timing_run("Site publication","publication-total",publish(dry_run = dry_run))
    if(is.list(publication) && is.data.frame(publication$weather_report) &&
        is.list(weather) && weather$status %in% c("READY","PARTIAL"))
      weather$coverage <- publication$weather_report
    if (is.list(publication) && identical(publication$weather_validation,FALSE)) {
      weather <- list(status="ERROR",error="Rendered weather assets were quarantined.")
      send("warning","Weather assets failed rendered validation; the optional panel was disabled. Core publication continued.")
    }
    if (dry_run) {
      record$status <- "PREVIEW"
    } else {
      # Render may refresh generated source files, so store its final signature.
      swc_daily_publish_write_marker(marker_path, swc_timing_run("Fingerprint published source site","fingerprint",site_fingerprint()))
      record$status <- "PUBLISHED"
      record$published <- TRUE
    }
    lines <- finish(if (dry_run) NULL else "success")
    invisible(list(status = record$status, prism = prism, snow = snow,
                   stations = stations, explorer = explorer, weather = weather, monthly = monthly, interactive = interactive,storm_reports=storm_reports,nws_hazards=nws_hazards,streamflow=streamflow,wildfire=wildfire,
                   destination = destination,
                   published = record$published,
                   validation = if (is.list(publication)) publication$validation
                   else NULL,
                   elapsed_seconds = record$elapsed_seconds,
                   summary_lines = lines))
  }, error = function(error) {
    record$error <- conditionMessage(error)
    finish("error", failed_stage = stage)
    stop(error)
  })
}
