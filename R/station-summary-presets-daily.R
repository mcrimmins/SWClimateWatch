# Standard station integration. Extra summaries read the already refreshed caches.
source("R/station-summary-presets-reuse.R", local = TRUE)

station_daily_preset_periods <- c("7day", "30day", "90day", "6month", "12month", "monsoon", "water_year")

station_daily_preset_rows <- function(stations, caches, snapshot, baseline,
    directory = "data/processed/acis-stations/station-summary-presets",
    report = "data/diagnostics/station-summary-presets-daily/workload.csv") {
  stopifnot(setequal(unique(baseline$period), station_daily_preset_periods[1:5]),
            nrow(baseline) == nrow(stations) * 5L)
  available <- !vapply(caches, is.null, logical(1))
  parts <- list(); workload <- NULL
  if (any(available)) {
    result <- station_reuse_run(stations[available,,drop=FALSE], caches[available],
      snapshot, directory, baseline)
    parts[[1L]] <- result$rows; workload <- result$summary
  }
  # Missing caches retain the existing unavailable-data semantics; never fetch.
  if (any(!available)) {
    context <- station_presets_context(TRUE)
    missing <- lapply(c("monsoon", "water_year"), function(period) {
      w <- station_preset_window(snapshot, period)
      x <- context$acis_station_explorer_rows(stations[!available,,drop=FALSE],
        w$end, caches=caches[!available], periods=period)
      x$as_of <- as.character(snapshot); x$period_end <- as.character(w$end)
      for (field in grep("^freeze_", names(baseline), value=TRUE))
        x[[field]] <- baseline[[field]][match(x$uid, baseline$uid)]
      x
    })
    parts <- c(parts, missing)
  }
  added <- do.call(rbind, parts)
  # Identity/locations can change even when observations and references do not.
  identity <- intersect(c("sid", "name", "role", "latitude", "longitude", "state"), names(added))
  for (field in intersect(identity, names(baseline)))
    added[[field]] <- baseline[[field]][match(added$uid, baseline$uid)]
  baseline$period_end <- baseline$as_of
  rows <- rbind(baseline[,names(added),drop=FALSE], added)
  station_daily_preset_validate_rows(rows)
  if (is.null(workload)) workload <- data.frame(stations=0L, snapshot=as.character(snapshot), requests=0L, seconds=0)
  workload$configured <- nrow(stations); workload$unavailable_caches <- sum(!available)
  workload$rows <- nrow(rows)
  dir.create(dirname(report), recursive=TRUE, showWarnings=FALSE)
  write.csv(workload, report, row.names=FALSE)
  rows
}

station_daily_preset_validate_rows <- function(rows) {
  stopifnot(length(unique(rows$as_of)) == 1L, !anyDuplicated(rows[c("uid", "period")]),
    setequal(unique(rows$period), station_daily_preset_periods),
    all(table(rows$uid) == 7L), "period_end" %in% names(rows))
  for (period in c("monsoon", "water_year")) {
    w <- station_preset_window(rows$as_of[1L], period); x <- rows[rows$period == period,]
    stopifnot(all(x$period_start == as.character(w$start)),
      all(x$period_end == as.character(w$end)), all(x$period_days == w$days))
  }
  invisible(TRUE)
}

station_daily_preset_assets <- function(directory) {
  read <- function(file) paste(readLines(file.path(directory,file), warn=FALSE, encoding="UTF-8"),collapse="\n")
  write <- function(text,file) writeLines(enc2utf8(text),file.path(directory,file),useBytes=TRUE)
  js <- station_presets_browser(read("explorer.js"))
  js <- gsub('../../acis-stations/station-explorer-prototype/seasonal/index.html?',
    'seasonal/index.html?',js,fixed=TRUE)
  write(js,"explorer.js")
  write(station_presets_exports(read("station-chart-tools.js")),"station-chart-tools.js")
  html <- read("index.html")
  html <- station_presets_replace(html,'<option value="12month">12 months</option>',
    '<option value="12month">12 months</option><option value="monsoon">Monsoon</option><option value="water_year">Water year</option>')
  html <- station_presets_replace(html,'<p>Source: RCC-ACIS station observations.',
    '<p>Monsoon: June 15–September 30, to date during the season or the latest completed season. Water year: October 1 through the snapshot. Labels show the year and exact dates. Historical comparisons use matching calendar endpoints; February 29 uses February 28 in non-leap years. Freeze statistics remain snapshot-based.</p><p>Source: RCC-ACIS station observations.')
  write(html,"index.html")
  invisible(directory)
}

station_daily_preset_validate_assets <- function(directory) {
  read <- function(path)paste(readLines(path,warn=FALSE,encoding="UTF-8"),collapse="\n")
  expected_js <- station_presets_browser(read("scripts/station-explorer-assets/explorer.js"))
  expected_js <- gsub('../../acis-stations/station-explorer-prototype/seasonal/index.html?',
    'seasonal/index.html?',expected_js,fixed=TRUE)
  expected_exports <- station_presets_exports(read("scripts/station-explorer-assets/station-chart-tools.js"))
  if(!identical(read(file.path(directory,"explorer.js")),expected_js) ||
     !identical(read(file.path(directory,"station-chart-tools.js")),expected_exports))
    stop("Station preset browser assets were replaced or differ from the supported templates; publication stopped.")
  html <- read(file.path(directory,"index.html"))
  if(!all(vapply(c('value="monsoon"','value="water_year"'),grepl,logical(1),x=html,fixed=TRUE)))
    stop("Station preset controls are missing; publication stopped.")
  invisible(TRUE)
}

station_daily_presets_publication <- function(output_dir, destination, root=".") {
  stopifnot(destination %in% paste0("s3://cales-climate-reports/climate/",c("watch/","watch-staging/")))
  source_dir <- file.path(root,"site/stations")
  rendered <- file.path(output_dir,"stations")
  station_daily_preset_validate_assets(source_dir)
  station_daily_preset_validate_assets(rendered)
  rows <- read.csv(file.path(source_dir,"station-explorer-data.csv"),stringsAsFactors=FALSE)
  station_daily_preset_validate_rows(rows)
  files <- c("index.html","explorer.js","station-chart-tools.js","station-explorer-data.csv",
    paste0("station-details/",unique(rows$uid),".json"))
  hash <- function(dir) vapply(file.path(dir,files),function(p) digest::digest(file=p,algo="sha256",serialize=FALSE),character(1))
  stopifnot(identical(unname(hash(source_dir)),unname(hash(rendered))))
  html <- paste(readLines(file.path(rendered,"index.html"),warn=FALSE,encoding="UTF-8"),collapse="\n")
  payload <- jsonlite::fromJSON(sub('(?s).*<script id="explorer-data" type="application/json">(.*?)</script>.*','\\1',html,perl=TRUE))
  stopifnot(payload$as_of==rows$as_of[1L], nrow(payload$periods)==7L,
    setequal(payload$periods$id,station_daily_preset_periods))
  station_daily_preset_validate_rows(payload$stations)
  key <- function(x)paste(x$uid,x$period)
  stopifnot(setequal(key(rows),key(payload$stations)))
  match_rows <- match(key(rows),key(payload$stations))
  for(field in c("as_of","period_start","period_end","period_days"))
    stopifnot(identical(as.character(rows[[field]]),as.character(payload$stations[[field]][match_rows])))
  for(period in c("monsoon","water_year")) {
    p <- payload$periods[payload$periods$id==period,]; w <- station_preset_window(rows$as_of[1L],period)
    stopifnot(p$start==as.character(w$start),p$end==as.character(w$end),p$label==w$label)
  }
  # Preserve the existing chart, seasonal and historical tools.
  js <- paste(readLines(file.path(rendered,"explorer.js"),warn=FALSE),collapse="\n")
  stopifnot(grepl('src="seasonal/index.html?',js,fixed=TRUE),
    grepl("SWCStationHistoryTabs",js,fixed=TRUE),grepl("SWCStationMonthlyClimatology",js,fixed=TRUE),
    file.exists(file.path(rendered,"seasonal/index.html")),
    grepl("station-history-tabs",html,fixed=TRUE))
  workload <- read.csv(file.path(root,"data/diagnostics/station-summary-presets-daily/workload.csv"))
  stopifnot(workload$snapshot==rows$as_of[1L],workload$configured==length(unique(rows$uid)),
    workload$rows==nrow(rows),workload$requests==0L)
  list(destination=destination,snapshot=rows$as_of[1L],stations=length(unique(rows$uid)),
    files=files,sha256=unname(hash(source_dir)),workload=workload)
}

station_daily_presets_success_path <- function(destination,root=".") {
  stopifnot(destination %in% paste0("s3://cales-climate-reports/climate/",c("watch/","watch-staging/")))
  file.path(root,"data/diagnostics/station-summary-presets-daily",
    if(endsWith(destination,"watch-staging/"))"staging-publication.rds"else"production-publication.rds")
}

commit_station_daily_presets <- function(output_dir,destination,root=".") {
  record <- station_daily_presets_publication(output_dir,destination,root)
  record$publication_date <- as.character(as.Date(Sys.time(),tz="America/Phoenix"))
  record$published_utc <- format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC")
  path <- station_daily_presets_success_path(destination,root)
  dir.create(dirname(path),recursive=TRUE,showWarnings=FALSE)
  temp <- tempfile(tmpdir=dirname(path)); on.exit(unlink(temp),add=TRUE)
  saveRDS(record,temp)
  if(!file.copy(temp,path,overwrite=TRUE))stop("Could not save station preset publication record.")
  invisible(record)
}
