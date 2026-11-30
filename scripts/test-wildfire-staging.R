source("R/wildfire-staging.R")
# Exercise path rejection and static routing with a tiny cross-year fixture.
stopifnot(!wildfire_safe_path("../escape"),!wildfire_safe_path("/absolute"),!wildfire_safe_path("data//file"),wildfire_safe_path("data/raw/wildfire-pilot/a.json"))
work<-tempfile("wildfire-staging-test-");dir.create(work)
tryCatch({
 original<-file.path(work,"accepted");output<-file.path(work,"trial");dir.create(original);dir.create(output)
 catalog<-list(months=list(list(kind="archive",water_year=2025L,month="2025-07",dates=list("2025-07-04"),viewer="months/2025-07/index.html")))
 jsonlite::write_json(catalog,file.path(original,"connected-catalog.json"),auto_unbox=TRUE)
 writeLines('<html><head></head><body>Shell</body></html>',file.path(original,"index.html"))
 client<-paste(readLines("scripts/daily-explorer-assets/explorer.js",warn=FALSE),collapse="\n")
 for(f in c("current/index.html","months/2025-07/index.html")){
  dir.create(dirname(file.path(original,f)),recursive=TRUE)
  writeLines('<html><head><base href="../../"><script src="connected/explorer.swc-0123456789abcdef.js" defer></script></head><body><details id="streamflow-panel"></details><details id="storm-panel"></details><p id="storm-timeline-note"></p><div id="storm-timeline-legend" class="storm-legend"></div><div id="timeline" class="timeline"></div><p id="storm-timeline-detail"></p><details id="circulation-panel"></details></body></html>',file.path(original,f))
  writeLines(client,file.path(original,dirname(f),"explorer.swc-0123456789abcdef.js"))
  wildfire_copy(file.path(original,f),file.path(output,f))
 }
 wildfire_copy(file.path(original,"index.html"),file.path(output,"index.html"))
 writeLines('<details id="wildfire-panel"></details>',file.path(output,"wildfire-panel.html"))
 pages<-wildfire_stage_pages(original,output)
 stopifnot(length(pages)==3L)
 for(f in pages[-1]){
  h<-wildfire_read(file.path(output,f));for(hook in c('class="event-row-labels"','id="show-report-row"','id="show-hazard-row"','id="hazard-frame"','timeline-ui/hazards-explorer.js','timeline-ui/hazards-explorer.css'))stopifnot(grepl(hook,h,fixed=TRUE))
  stopifnot(length(gregexpr('id="storm-timeline-legend"',h,fixed=TRUE)[[1]])==1L)
  twice<-wildfire_timeline_html(h,"/climate/watch-staging/daily-explorer/wildfire-trial/");stopifnot(length(gregexpr('id="show-report-row"',twice,fixed=TRUE)[[1]])==1L)
 }
 if(file.exists("data/diagnostics/wildfire-staged-current.html")){
  h<-wildfire_timeline_html(wildfire_read("data/diagnostics/wildfire-staged-current.html"),"/climate/watch-staging/daily-explorer/wildfire-trial/")
  stopifnot(grepl('class="event-row-labels"',h,fixed=TRUE),grepl('timeline-ui/hazards-explorer.js',h,fixed=TRUE))
 }
 for(f in pages)stopifnot(grepl('wildfire-trial/explorer-context.js',wildfire_read(file.path(output,f)),fixed=TRUE))
 for(f in pages[-1]){
  html<-wildfire_read(file.path(output,f));stopifnot(grepl('wildfire-centered.js',html,fixed=TRUE),grepl('id="streamflow-panel"',html,fixed=TRUE),grepl('id="wildfire-panel"',html,fixed=TRUE))
  code<-wildfire_read(file.path(output,dirname(f),"wildfire-centered.js"));stopifnot(grepl('i - (monthly ? 14 : 3)',code,fixed=TRUE))
 }
 stopifnot(grepl('/climate/watch-staging/daily-explorer/archive/wy2025/months/2025-07/',wildfire_read(file.path(output,"months/2025-07/index.html")),fixed=TRUE))
 message("PASS: safe seed paths, current/archive static bases, shared controls, preserved Streamflow and centered clients.")
},finally=unlink(work,recursive=TRUE))
