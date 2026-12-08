# Template publication only. Does not source AI modules or make API requests.
synopsis_publication_paths <- function(destination, root = ".") {
  key <- substr(digest::digest(destination, algo = "sha256"), 1L, 12L)
  directory <- file.path(root, "data/diagnostics/conditions-synopsis/publication", key)
  list(directory = directory, success = file.path(directory, "last-success.rds"), pending = file.path(directory, "pending.rds"))
}

synopsis_site_context <- function(root) {
  context <- new.env(parent = globalenv())
  for (file in c("config.R", "acis-prism.R", "process-prism.R", "build-current-prism-maps.R",
      "conditions-synopsis-evidence.R", "conditions-synopsis-template.R", "conditions-synopsis-regional-highlights.R"))
    sys.source(file.path(root, "R", file), envir = context)
  context
}
synopsis_site_daily_context <- function(root) {
  context<-new.env(parent=globalenv())
  source(file.path(root,"R/conditions-synopsis-impacts-daily.R"),local=context)
  context
}

stage_conditions_synopsis <- function(root = ".", destination = "local-preview", today = Sys.Date(), builder = NULL,
    context_loader = synopsis_site_context,impact_builder=NULL,daily_context_loader=synopsis_site_daily_context) {
  impacts_enabled<-identical(tolower(Sys.getenv("SWC_SYNOPSIS_IMPACTS","false")),"true")
  daily<-if(impacts_enabled)daily_context_loader(root)else NULL
  if(impacts_enabled)daily$synopsis_daily_guard(destination)
  paths <- synopsis_publication_paths(destination, root)
  dir.create(paths$directory, recursive = TRUE, showWarnings = FALSE)
  context <- context_loader(root)
  if (is.null(builder)) builder <- function() context$build_conditions_synopsis_evidence(root = root, today = today)
  prior <- if (file.exists(paths$success)) tryCatch(readRDS(paths$success), error = function(e) NULL) else NULL
  if(impacts_enabled&&file.exists(paths$success)&&is.null(prior))stop("Cannot read successful synopsis/history state; restore the verified state before publishing.")
  status <- "READY"; note <- ""; date <- NA_character_; evidence <- NULL; draft <- NULL
  tryCatch({
    evidence <- builder(); date <- evidence$snapshot_date
    if (!is.null(evidence$data_kind) && evidence$data_kind == "synthetic_validation") stop("Synthetic evidence cannot be staged for publication.")
    if (!nrow(evidence$facts) || !all(evidence$facts$status == "AVAILABLE_CACHED")) stop("Core regional evidence is incomplete.")
    # Compare with actual cached daily data when a manifest is present. Never
    # present an older shared derived-grid date as current after a failed build.
    manifest <- file.path(root, "data/processed/prism/manifest.csv")
    if (file.exists(manifest)) {
      endpoint <- context$latest_common_prism_date(c("maxt", "mint", "pcpn"),
        processed_manifest = context$read_prism_manifest(manifest))
      if (as.character(endpoint) != date) stop("Synopsis derived grids lag the latest common daily PRISM date.")
    }
    draft <- context$build_conditions_synopsis_draft(evidence, root = root,
      output_dir = file.path(paths$directory, "draft"), track_preview = FALSE, show_review_candidates = FALSE,
      publication_snapshot = prior, comparison_origin = "successful_publication")
  }, error = function(e) {status <<- "WAITING"; note <<- conditionMessage(e)})
  site_base <- if(grepl("^s3://",destination)) sub("^s3://[^/]+/","https://cales.arizona.edu/",destination) else
    "https://cales.arizona.edu/climate/watch/"
  support_manifest <- data.frame()
  support_base <- ""
  if(status=="READY") {
    support_dir <- file.path(paths$directory,"draft/support")
    files <- sort(list.files(support_dir,pattern="\\.html$",full.names=TRUE))
    if(length(files)&&any(vapply(files,function(p)any(grepl('src="temperature-7day.png"',readLines(p,warn=FALSE),fixed=TRUE)),logical(1))))
      files <- c(files,file.path(support_dir,"temperature-7day.png"))
    if(length(files)) {
      key <- paste0(date,"-",substr(digest::digest(list(destination=destination,names=basename(files),md5=unname(tools::md5sum(files)))),1L,12L))
      target <- file.path(root,"site/synopsis-evidence",key)
      dir.create(target,recursive=TRUE,showWarnings=FALSE)
      if(!all(file.copy(files,target,overwrite=TRUE)))stop("Could not stage synopsis supporting evidence.")
      for(file in files[grepl("[.]html$",files)]) {
        html <- readLines(file,warn=FALSE,encoding="UTF-8")
        html <- gsub("https://cales.arizona.edu/climate/watch/",site_base,html,fixed=TRUE)
        writeLines(html,file.path(target,basename(file)),useBytes=TRUE)
      }
      support_manifest <- data.frame(path=file.path("synopsis-evidence",key,basename(files)),md5=unname(tools::md5sum(file.path(target,basename(files)))))
      support_base <- paste0("synopsis-evidence/",key,"/")
    }
  }
  impact_result<-NULL;impact_url<-""
  if(status=="READY"&&impacts_enabled) {
    impact_result<-if(is.null(impact_builder))daily$synopsis_daily_case(date,root)else impact_builder(date,root)
    stopifnot(identical(impact_result$case$window$date,date),impact_result$case$window$days==7L,impact_result$requests==0L)
    message(sprintf("Synopsis impacts: %s; %d highlights; 0 source requests (%.2fs).",impact_result$case$status,length(impact_result$case$selected),impact_result$seconds))
    impact_key<-paste0(date,"-",substr(digest::digest(impact_result$case,algo="sha256"),1L,16L))
    impact_relative<-paste0("synopsis-evidence/impacts/",impact_key)
    target<-file.path(root,"site",impact_relative)
    daily$synopsis_daily_impact_support(impact_result$case,target,site_base)
    impact_files<-file.path(impact_relative,c("index.html","evidence.json","build-summary.csv"))
    support_manifest<-rbind(support_manifest,daily$synopsis_daily_files(root,impact_files))
    impact_url<-paste0(site_base,impact_relative,"/index.html")
  }
  for(i in seq_along(draft$blocks)) if(!is.null(draft$blocks[[i]]$support_link))
    draft$blocks[[i]]$links <- c(paste0(support_base,basename(draft$blocks[[i]]$support_link)),draft$blocks[[i]]$links)
  escape <- context$synopsis_escape_html
  settings <- context$synopsis_format_settings(if (is.null(evidence)) list(unusual_station_percentile = 90) else evidence$configuration)
  css <- if (settings$enabled) paste0('.synopsis-content .signal-', names(settings$colors), '{color:', unlist(settings$colors), ';}', collapse = '') else ''
  content <- c(paste0('<style>.synopsis-content{max-width:1050px;line-height:1.65}.synopsis-content h3{font-size:1.2rem;margin-top:1.5rem}.synopsis-content li{margin-bottom:14px}.synopsis-content small{font-size:.85em;color:#566b75}.synopsis-content details{margin:20px 0}.synopsis-waiting{padding:16px;background:#fff4df}.synopsis-date{color:#566b75}', css, '</style>'),
    paste0('<section class="synopsis-content" data-synopsis-status="', status, '" data-synopsis-date="', ifelse(is.na(date), "unavailable", date), '">'))
  if (status == "READY") {
    content <- c(content, paste0('<p class="synopsis-date"><strong>Data through ', escape(context$synopsis_date_text(date)), '</strong></p>'))
    for (section in c("Past 7 days", "Past 30 days", "Water year so far")) {
      blocks <- Filter(function(b) b$section == section, draft$blocks)
      content <- c(content, paste0('<h3>', section, '</h3><ul>'), vapply(blocks, function(b) paste0('<li>',
        context$synopsis_format_text(b$text, b$emphasis),
        if (length(b$links)) paste0('<br><small>', paste0('<a href="',site_base, escape(b$links), '">',
          ifelse(grepl('synopsis-evidence/',b$links,fixed=TRUE),'Evidence and matching dates',ifelse(grepl('station-conditions', b$links), 'Station Conditions', 'Related map')), '</a>', collapse = ' \u00b7 '), '</small>') else '', '</li>'), character(1)), '</ul>')
    }
    if(impacts_enabled)content<-c(content,daily$synopsis_daily_impact_fragment(impact_result$case,impact_url))
    details <- jsonlite::read_json(file.path(paths$directory, "draft/draft-evidence.json"))
    limits <- unlist(details$limitations)
    limits <- sub("Public links may display a newer date than this local draft.", "Supporting products may use a newer observation date than this synopsis cutoff.", limits, fixed = TRUE)
    content <- c(content, paste0('<p><a href="',site_base,'pages/current-snow.html">Current Snow: latest SWE and snowpack changes</a></p>'),
      '<details><summary>Reading this synopsis</summary><ul>', paste0('<li>', escape(limits), '</li>'), '</ul></details>')
  } else content <- c(content, '<p class="synopsis-waiting"><strong>Synopsis temporarily unavailable.</strong> The current inputs did not pass the evidence checks. Use the Maps tab and individual products for the latest verified conditions.</p>')
  content <- c(content, '</section>')
  history_entry<-NULL
  if(status=="READY"&&impacts_enabled) {
    current_support<-support_manifest
    edition<-as.character(today)
    key<-paste0(edition,"-",substr(digest::digest(list(content,edition),algo="sha256"),1L,16L))
    relative<-paste0("synopsis-evidence/daily/",key,"/index.html")
    target<-file.path(root,"site",relative);dir.create(dirname(target),recursive=TRUE,showWarnings=FALSE)
    html<-c('<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Daily conditions synopsis</title>',
      '<style>body{font:17px/1.6 system-ui;color:#26383f;margin:2rem auto;padding:0 1rem;max-width:1050px}a{color:#08718b}li{margin:12px 0}</style>',
      paste0('<p data-synopsis-publication="true" data-edition-date="',edition,'" data-cutoff="',date,'">Daily synopsis edition ',edition,
        '. Data through ',date,'. <a href="',site_base,'pages/synopsis.html">Current synopsis</a></p>'),content,'</html>')
    writeLines(html,target,useBytes=TRUE)
    history_entry<-list(id=key,publication_date=edition,edition_date=edition,snapshot_date=date,path=relative,
      files=rbind(current_support,daily$synopsis_daily_files(root,relative)))
    catalog<-daily$synopsis_daily_catalog(prior)
    catalog<-Filter(function(e)e$publication_date>=as.character(as.Date(today)-6L)&&e$publication_date<=edition,catalog)
    manifests<-lapply(catalog,`[[`,"files")
    support_manifest<-do.call(rbind,c(list(history_entry$files),manifests))
    support_manifest<-support_manifest[!duplicated(support_manifest$path),,drop=FALSE]
    content<-c(head(content,-1L),daily$synopsis_daily_menu(catalog,today,site_base,history_entry),tail(content,1L))
  }
  pages <- file.path(root, "site/pages"); dir.create(pages, recursive = TRUE, showWarnings = FALSE)
  writeLines(c('```{=html}', content, '```'), file.path(pages, "_synopsis-content.qmd"), useBytes = TRUE)
  writeLines(c('---', 'title: "Conditions synopsis"', 'toc: false', '---', '',
    '[Home dashboard](../index.qmd)', '', '{{< include _synopsis-content.qmd >}}'), file.path(pages, "synopsis.qmd"), useBytes = TRUE)
  payload <- list(status = status, date = date, destination = destination, note = note,
    impacts_enabled=impacts_enabled,impact=impact_result,history_entry=history_entry,history_prior=if(impacts_enabled)daily$synopsis_daily_catalog(prior)else NULL,
    support_manifest=support_manifest,
    fragment_md5 = unname(tools::md5sum(file.path(pages, "_synopsis-content.qmd"))))
  if (status == "READY") {
    snapshot <- context$synopsis_comparison_context(evidence, NULL)$state$latest
    payload$snapshot <- list(kind = "successful_publication", latest = snapshot)
    # Disabling an optional panel must not erase an existing successful history.
    if(!is.null(prior$history_catalog))payload$snapshot$history_catalog<-prior$history_catalog
  }
  saveRDS(payload, paths$pending)
  utils::write.csv(data.frame(status = status, date = date, note = note), file.path(paths$directory, "status.csv"), row.names = FALSE, na = "")
  message("Template synopsis: ", status, if (!is.na(date)) paste0(" (", date, ")") else "", "; no API requests.")
  invisible(payload)
}

validate_conditions_synopsis_publication <- function(output_dir, destination, root = ".") {
  paths <- synopsis_publication_paths(destination, root)
  if (!file.exists(paths$pending)) stop("Synopsis staging record is missing; S3 sync stopped.")
  payload <- readRDS(paths$pending)
  fragment <- file.path(root, "site/pages/_synopsis-content.qmd")
  if (!identical(payload$destination, destination) || !file.exists(fragment) ||
      !identical(payload$fragment_md5, unname(tools::md5sum(fragment)))) stop("Synopsis staging evidence changed; S3 sync stopped.")
  support <- payload$support_manifest
  if(is.data.frame(support)&&nrow(support)) {
    paths <- file.path(output_dir,support$path)
    if(!all(file.exists(paths))||!identical(unname(tools::md5sum(paths)),support$md5))
      stop("Rendered synopsis supporting evidence is missing or changed; S3 sync stopped.")
  }
  if(isTRUE(payload$impacts_enabled)&&payload$status=="READY") {
    inputs<-payload$impact$inputs
    if(nrow(inputs)&&(!all(file.exists(inputs$path))||!identical(unname(tools::md5sum(inputs$path)),inputs$md5)))
      stop("Synopsis impact inputs changed after staging; S3 sync stopped.")
  }
  for (file in c("index.html", "pages/synopsis.html")) {
    path <- file.path(output_dir, file)
    if (!file.exists(path)) stop("Rendered synopsis/home page is missing; S3 sync stopped.")
    # Parse the file directly so libxml honors its UTF-8 declaration on Windows.
    doc <- xml2::read_html(path)
    nodes <- xml2::xml_find_all(doc, '//*[@data-synopsis-status]')
    if (length(nodes) != 1L || xml2::xml_attr(nodes, "data-synopsis-status") != payload$status ||
        xml2::xml_attr(nodes, "data-synopsis-date") != ifelse(is.na(payload$date), "unavailable", payload$date))
      stop("Rendered synopsis status/date does not match staged evidence; S3 sync stopped.")
    if (grepl("review candidates|AI-written|SYNTHETIC VALIDATION", xml2::xml_text(nodes), ignore.case = TRUE))
      stop("Development/AI synopsis content reached rendered output; S3 sync stopped.")
    if (payload$status == "READY" && !all(vapply(c("Past 7 days", "Past 30 days", "Water year so far"),
      function(s) grepl(s, xml2::xml_text(nodes), fixed = TRUE), logical(1)))) stop("Rendered synopsis sections are incomplete; S3 sync stopped.")
    if(isTRUE(payload$impacts_enabled)&&payload$status=="READY") {
      impact<-xml2::xml_find_all(nodes,'.//*[@data-synopsis-impacts="true"]')
      history<-xml2::xml_find_all(nodes,'.//*[@data-synopsis-history="true"]')
      if(length(impact)!=1L||length(history)!=1L||xml2::xml_attr(impact,"data-impact-date")!=payload$date)
        stop("Rendered impact section or daily history is missing/misdated; S3 sync stopped.")
    }
    if (file == "index.html") {
      tabs <- xml2::xml_find_all(doc, '//*[@role="tab"]')
      text <- trimws(xml2::xml_text(tabs))
      selected <- xml2::xml_attr(tabs, "aria-selected")
      if (!any(text == "Maps" & selected == "true", na.rm = TRUE) || !any(text == "Synopsis" & selected == "false", na.rm = TRUE))
        stop("Home Maps/Synopsis tabs are missing or Maps is not the default; S3 sync stopped.")
    }
  }
  invisible(payload)
}

commit_conditions_synopsis_publication <- function(destination, root = ".", dry_run = FALSE,published_at=Sys.time(),daily_context_loader=synopsis_site_daily_context) {
  if (dry_run) return(invisible(FALSE))
  paths <- synopsis_publication_paths(destination, root)
  pending <- readRDS(paths$pending)
  # A waiting page must not become the baseline for future climate claims.
  if (!identical(pending$status, "READY")) return(invisible(FALSE))
  if(isTRUE(pending$impacts_enabled)) {
    daily<-daily_context_loader(root)
    entry<-pending$history_entry
    if(is.null(entry))stop("Missing pending synopsis history.")
    entry$publication_date<-as.character(as.Date(published_at,tz="America/Phoenix"))
    entry$published_utc<-format(published_at,"%Y-%m-%dT%H:%M:%SZ",tz="UTC")
    prior<-Filter(function(e)e$publication_date!=entry$publication_date&&
      e$publication_date>=as.character(as.Date(entry$publication_date)-6L)&&e$publication_date<=entry$publication_date,pending$history_prior)
    pending$snapshot$history_catalog<-c(list(entry),prior)
    pending$snapshot$impacts_enabled<-TRUE
    daily$synopsis_daily_save_success(pending$snapshot,paths$success)
    utils::write.csv(data.frame(status="PUBLISHED",publication_date=entry$publication_date,date=pending$date,
      history_entries=length(pending$snapshot$history_catalog),requests=0L,impact_status=pending$impact$case$status,
      impact_seconds=pending$impact$seconds,published_utc=entry$published_utc),file.path(paths$directory,"daily-status.csv"),row.names=FALSE)
  }else saveRDS(pending$snapshot, paths$success)
  invisible(TRUE)
}
