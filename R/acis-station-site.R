# Publishable snapshot of the screened, local ACIS station explorer.
# Source after the station explorer and publication-audit modules.
.swc_station_module_files <- Filter(function(x)is.character(x)&&length(x)==1L,
  lapply(sys.frames(),function(frame)frame$ofile))
source(file.path(dirname(tail(.swc_station_module_files,1)[[1]]),"acis-station-monthly-climatology.R"),local=TRUE)
source(file.path(dirname(tail(.swc_station_module_files,1)[[1]]),"site-cache.R"),local=TRUE)
source(file.path(dirname(tail(.swc_station_module_files,1)[[1]]),"workflow-timing.R"),local=TRUE)
for (.swc_history_module in c("station-custom-dates-pilot.R","station-history-integration.R","station-history-daily.R"))
  source(file.path(dirname(tail(.swc_station_module_files,1)[[1]]),.swc_history_module),local=TRUE)
rm(.swc_station_module_files,.swc_history_module)

swc_station_beta_files <- c(
  "index.html", "explorer.js", "explorer.css", "leaflet.js", "leaflet.css",
  "temperature-normals.js", "temperature-normals.css",
  "leaflet-package-LICENSE", "station-explorer-data.csv",
  "coverage-by-station.csv", "coverage-summary.csv")

swc_station_beta_snapshot <- function(directory) {
  js_path <- file.path(directory,"explorer.js")
  explorer_js <- if(file.exists(js_path)) paste(readLines(js_path,warn=FALSE),collapse="\n") else ""
  integrated_charts <- grepl("SWCStationTemperatureNormals",explorer_js,fixed=TRUE)
  required_files <- if(integrated_charts) swc_station_beta_files else
    setdiff(swc_station_beta_files,c("temperature-normals.js","temperature-normals.css"))
  if(grepl("SWCStationChartTools",explorer_js,fixed=TRUE))
    required_files <- c(required_files,"station-chart-tools.js")
  monthly_charts <- grepl("SWCStationMonthlyClimatology",explorer_js,fixed=TRUE)
  if(monthly_charts)required_files <- c(required_files,"monthly-climatology.js","monthly-climatology.css")
  paths <- file.path(directory, required_files)
  if (!all(file.exists(paths)) || any(file.info(paths)$size <= 0))
    stop("Station snapshot is missing a required nonempty file.", call. = FALSE)
  rows <- read.csv(file.path(directory, "station-explorer-data.csv"),
                   stringsAsFactors = FALSE)
  required <- c("uid", "role", "period", "as_of", "pcpn_status",
                "tmean_status", "pcpn_value", "tmean_value",
                "pcpn_anomaly", "pcpn_percentile")
  if (!nrow(rows) || !all(required %in% names(rows)) ||
      length(unique(rows$as_of)) != 1L ||
      is.na(as.Date(rows$as_of[[1L]])) ||
      anyDuplicated(rows[c("uid", "period")]) ||
      !(setequal(unique(rows$period), acis_station_explorer_periods) ||
        setequal(unique(rows$period), c(acis_station_explorer_periods, "monsoon", "water_year"))))
    stop("Station snapshot has invalid data or period coverage.", call. = FALSE)
  if (any(rows$period %in% c("monsoon", "water_year")))
    swc_station_presets_module()$station_daily_preset_validate_rows(rows)
  details <- file.path(directory, "station-details",
                       paste0(unique(rows$uid), ".json"))
  if (!all(file.exists(details)) || any(file.info(details)$size <= 0))
    stop("Station snapshot is missing one or more station details.", call. = FALSE)
  html <- paste(readLines(file.path(directory, "index.html"), warn = FALSE),
                collapse = "\n")
  if (!grepl("id=\"explorer-data\"", html, fixed = TRUE) ||
      !grepl(rows$as_of[[1L]], html, fixed = TRUE))
    stop("Station snapshot HTML does not match its data date.", call. = FALSE)
  if (any(rows$pcpn_status == "PROVISIONAL" &
          (is.finite(rows$pcpn_anomaly) | is.finite(rows$pcpn_percentile))))
    stop("A provisional precipitation total has a comparison value.",
         call. = FALSE)
  if(monthly_charts&&(!grepl('src="monthly-climatology(\\.swc-[a-f0-9]{16})?\\.js"',html)||
      !grepl('href="monthly-climatology(\\.swc-[a-f0-9]{16})?\\.css"',html)))
    stop("Station page does not link monthly climatology assets.",call.=FALSE)
  if (integrated_charts) {
    for (path in details) {
      detail <- jsonlite::read_json(path,simplifyVector=TRUE)
      required_daily <- c("normal_maxt","normal_mint","normal_years",
                          "record_high","record_low","record_pcpn","record_pcpn_status")
      if (!identical(as.character(detail$as_of),rows$as_of[[1L]]) ||
          !identical(paste0(detail$uid,".json"),basename(path)) ||
          !all(required_daily %in% names(detail$daily)) ||
          is.null(detail$temperature_reference) || is.null(detail$temperature_records) ||
          is.null(detail$precipitation_records))
        stop("Rebuild station details with daily normals and records before staging: ",path,
             call.=FALSE)
    }
  }
  if(monthly_charts)for(path in details) {
    detail<-jsonlite::read_json(path,simplifyVector=TRUE)
    validate_acis_station_monthly_detail(detail,sub("\\.json$","",basename(path)),rows$as_of[[1L]])
  }
  if (grepl("cumulative/index.html", explorer_js, fixed = TRUE))
    validate_acis_station_cumulative_site(file.path(directory, "cumulative"),
      unique(rows$uid), rows$as_of[[1L]])
  if (grepl("seasonal/index.html", explorer_js, fixed = TRUE)) {
    context <- new.env(parent=environment())
    sys.source(file.path("R","acis-station-seasonal-pilot.R"),envir=context)
    context$validate_station_seasonal_integration(directory)
  }
  if (grepl('src="station-history-tabs(\\.swc-[a-f0-9]{16})?\\.js"', html)) {
    context <- new.env(parent=environment())
    sys.source(file.path("R","station-history-integration.R"),envir=context)
    context$validate_station_history_integration(directory)
    swc_cache_validate_app(file.path(directory,"custom-history"))
  }
  list(date = as.Date(rows$as_of[[1L]]), rows = rows,
       stations = length(unique(rows$uid)),
       mapped = length(unique(rows$uid[rows$role == "fixed"])),
       provisional_30day = sum(rows$period == "30day" &
                                 rows$pcpn_status == "PROVISIONAL"),
       partial_temperature_30day = sum(rows$period == "30day" &
                                         rows$tmean_status == "PARTIAL"))
}

swc_station_beta_stage <- function(
    source_dir = file.path(swc_acis_station_dir, "station-explorer-prototype"),
    destination = file.path("site", "stations")) {
  parent <- normalizePath(dirname(destination), winslash = "/", mustWork = TRUE)
  if (basename(destination) != "stations" ||
      basename(parent) != "site" ||
      !file.exists(file.path(parent, "_quarto.yml")))
    stop("Station staging destination must be this site's stations directory.",
         call. = FALSE)
  snapshot <- swc_timing_run("station.validate_source_snapshot","station-snapshot-validation",swc_station_beta_snapshot(source_dir))
  if (dir.exists(destination)) {
    previous <- swc_timing_run("station.validate_previous_snapshot","station-snapshot-validation",swc_station_beta_snapshot(destination))
    if (previous$date > snapshot$date)
      stop("Refusing to replace a newer verified station snapshot.",
           call. = FALSE)
  }
  stage <- tempfile("stations-stage-", tmpdir = parent)
  backup <- tempfile("stations-backup-", tmpdir = parent)
  dir.create(stage)
  on.exit(if (dir.exists(stage)) unlink(stage, recursive = TRUE), add = TRUE)
  copied <- swc_timing_run("station.copy_main_assets","station-copy",file.copy(file.path(source_dir, swc_station_beta_files), stage))
  for(name in c("monthly-climatology.js","monthly-climatology.css"))
    if(file.exists(file.path(source_dir,name))&&!file.copy(file.path(source_dir,name),stage))
      stop("Could not copy station monthly climatology assets; last good page retained.")
  if(file.exists(file.path(source_dir,"station-chart-tools.js")) &&
     !file.copy(file.path(source_dir,"station-chart-tools.js"),stage))
    stop("Could not copy station chart controls; last good page retained.")
  dir.create(file.path(stage, "station-details"))
  details <- list.files(file.path(source_dir, "station-details"),
                        pattern = "^[0-9]+\\.json$", full.names = TRUE)
  detail_copied <- swc_timing_run("station.copy_detail_json","station-copy",file.copy(details, file.path(stage, "station-details")))
  if (!all(copied) || !length(details) || !all(detail_copied))
    stop("Could not copy the full station snapshot; last good page retained.",
         call. = FALSE)
  linked_js <- paste(readLines(file.path(source_dir,"explorer.js"),warn=FALSE),collapse="\n")
  if (grepl("cumulative/index.html",linked_js,fixed=TRUE) &&
      dir.exists(file.path(source_dir, "cumulative")) &&
      !swc_timing_run("station.copy_cumulative","station-copy",file.copy(file.path(source_dir, "cumulative"), stage, recursive = TRUE)))
    stop("Could not copy cumulative station resources; last good page retained.")
  if (grepl("seasonal/index.html",linked_js,fixed=TRUE) &&
      dir.exists(file.path(source_dir, "seasonal")) &&
      !swc_timing_run("station.copy_seasonal","station-copy",file.copy(file.path(source_dir, "seasonal"), stage, recursive = TRUE)))
    stop("Could not copy seasonal station resources; last good page retained.")
  history_html <- paste(readLines(file.path(source_dir,"index.html"),warn=FALSE),collapse="\n")
  if (grepl('src="station-history-tabs(\\.swc-[a-f0-9]{16})?\\.js"',history_html)) {
    extra <- c("station-history-tabs.js","station-history-tabs.css","integration-summary.csv","history-checksums.csv")
    if (!all(file.copy(file.path(source_dir,extra),stage)) ||
        !swc_timing_run("station.copy_historical_app","station-copy",file.copy(file.path(source_dir,"custom-history"),stage,recursive=TRUE,copy.date=TRUE)))
      stop("Could not copy historical station resources; last good page retained.")
    swc_timing_run("station.version_history_assets","station-assets",swc_cache_version_app(file.path(stage,"custom-history")))
  }
  swc_timing_run("station.version_assets","station-assets",swc_cache_version_app(stage))
  swc_timing_run("station.validate_candidate_snapshot","station-snapshot-validation",swc_station_beta_snapshot(stage))
  had_previous <- dir.exists(destination)
  if (had_previous && !file.rename(destination, backup))
    stop("Could not preserve the last good station page.", call. = FALSE)
  promoted <- file.rename(stage, destination)
  if (!promoted) {
    if (had_previous && !file.rename(backup, destination))
      stop("Station promotion failed and the previous page needs manual recovery at ",
           backup, call. = FALSE)
    stop("Station promotion failed; last good page restored.", call. = FALSE)
  }
  if (had_previous) unlink(backup, recursive = TRUE)
  snapshot
}

swc_station_beta_log <- function(row, path = file.path(
    "data", "diagnostics", "acis-stations", "beta-update-runs.csv")) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  write.table(row, path, sep = ",", row.names = FALSE,
              col.names = !file.exists(path) || file.info(path)$size == 0,
              append = file.exists(path) && file.info(path)$size > 0,
              qmethod = "double")
  invisible(path)
}

run_swc_station_beta_update <- function(today = Sys.Date(),
                                        max_requests = 62L,
                                        refresh_days = 45L,
                                        fetch = acis_station_fetch,
                                        log_path = file.path(
                                          "data", "diagnostics", "acis-stations",
                                          "beta-update-runs.csv")) {
  timing_context<-swc_timing_context("stations")
  on.exit(swc_timing_restore(timing_context),add=TRUE)
  started <- Sys.time()
  target <- as.Date(today) - 1L
  row <- data.frame(run_utc = format(started, "%Y-%m-%d %H:%M:%S UTC", tz = "UTC"),
                    target_date = as.character(target), status = "ERROR",
                    station_date = NA_character_, stations = NA_integer_,
                    mapped = NA_integer_, pending_caches = NA_integer_,
                    refresh_failures = NA_integer_, provisional_30day = NA_integer_,
                    partial_temperature_30day = NA_integer_,
                    error = NA_character_, elapsed_seconds = NA_real_)
  on.exit({
    row$elapsed_seconds <- round(as.numeric(difftime(Sys.time(), started,
                                                      units = "secs")), 3)
    swc_station_beta_log(row, log_path)
  }, add = TRUE)
  tryCatch({
    update <- swc_timing_run("station.refresh_and_build","station-total",run_acis_station_explorer_update_pilot(
      as_of = target, max_requests = max_requests,
      refresh_days = refresh_days, build_page = TRUE, fetch = fetch))
    if (is.na(update$page)) stop("Station explorer did not build a page.")
    # The publication screen writes the fully screened page and readiness files.
    swc_timing_run("station.publication_audit","station-total",sys.source(file.path("scripts", "audit-acis-station-publication.R"),
               envir = environment()))
    completion <- swc_timing_run("station.finish_snapshot","station-total",swc_station_beta_finish(source_dir=file.path(swc_acis_station_dir,"station-explorer-prototype")))
    snapshot <- completion$snapshot
    history <- completion$history
    row$status <- if (length(update$failures) || any(update$after$pending))
      "UPDATED_WITH_STALE_STATIONS" else "UPDATED"
    row$station_date <- as.character(snapshot$date)
    row$stations <- snapshot$stations
    row$mapped <- snapshot$mapped
    row$pending_caches <- sum(update$after$pending)
    row$refresh_failures <- length(update$failures)
    row$provisional_30day <- snapshot$provisional_30day
    row$partial_temperature_30day <- snapshot$partial_temperature_30day
    list(status = row$status, date = snapshot$date,
         stations = snapshot$stations, mapped = snapshot$mapped,
         pending = row$pending_caches, failures = update$failures,
         provisional_30day = snapshot$provisional_30day,
         partial_temperature_30day = snapshot$partial_temperature_30day,
         history = history)
  }, error = function(error) {
    row$error <<- conditionMessage(error)
    stop(error)
  })
}
