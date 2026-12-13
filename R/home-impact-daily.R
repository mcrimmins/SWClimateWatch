# Opt-in cached 30-day Home summary. No downloads or source updater calls.
.home_daily_source<-Filter(function(x)is.character(x)&&length(x)==1L&&grepl("home-impact-daily[.]R$",x),lapply(sys.frames(),function(f)f$ofile))
.home_daily_dir<-dirname(tail(.home_daily_source,1)[[1L]])
for(.f in c("home-impact-static-pilot.R","conditions-synopsis-impacts-daily.R","conditions-synopsis-site.R"))source(file.path(.home_daily_dir,.f),local=TRUE)
rm(.home_daily_source,.home_daily_dir,.f)
home_daily_enabled <- function()identical(tolower(Sys.getenv("SWC_HOME_IMPACTS","false")),"true")
home_daily_paths <- function(destination,root=".") {
  d<-file.path(root,"data/diagnostics/home-impact-daily",substr(digest::digest(destination,algo="sha256"),1L,12L))
  list(directory=d,pending=file.path(d,"pending.rds"),success=file.path(d,"last-success.rds"),status=file.path(d,"workflow-status.csv"))
}
home_daily_due <- function(destination,today=Sys.Date(),root=".") {
  synopsis_daily_guard(destination);p<-home_daily_paths(destination,root)
  if(!file.exists(p$success))return(TRUE)
  prior<-readRDS(p$success)
  !identical(prior$publication_date,as.character(today))
}
home_daily_case <- function(date,root=".") {
  x<-synopsis_daily_case(date,root,days=30L,products=c("reports","wildfire"))
  r<-x$case
  x$case<-list(label="Past 30 days",window=r$window,partial_demo=FALSE,
    reports=list(complete=r$reports$complete,count=r$reports$count,available_days=r$reports$available_days,
      expected_days=r$reports$expected_days,unmapped=length(r$reports$rows)-nrow(home_static_points(r$reports$rows)),rows=unname(r$reports$rows)),
    fires=list(complete=r$wildfire$complete,count=r$wildfire$new,
      unmapped=length(r$wildfire$incidents)-nrow(home_static_points(r$wildfire$incidents,TRUE)),rows=unname(r$wildfire$incidents)))
  x
}
home_daily_fragment <- function(c,relative) {
  esc<-impact_synopsis_escape
  reports<-if(c$reports$available_days>0L)as.character(c$reports$count)else"Unavailable"
  fires<-if(c$fires$complete)as.character(c$fires$count)else"Unavailable"
  date<-c$window$date;wy<-as.integer(substr(date,1,4))+(as.integer(substr(date,6,7))>=10L)
  explorer<-if(wy%in%c(2025L,2026L))paste0("daily-explorer/archive/wy",wy,"/")else"pages/daily-explorer.html"
  paste0('<section class="home-impact-summary" data-home-impact-date="',esc(date),'" data-home-impact-days="30" data-home-reports="',esc(reports),'" data-home-fires="',esc(fires),'">',
    '<style>.home-impact-summary{margin:24px 0;padding:20px;border:1px solid #d5e2e6;border-radius:9px;background:white}.home-impact-summary h2{font-size:1.4rem;margin-top:0}.home-impact-summary .home-impact-grid{display:grid;grid-template-columns:minmax(0,1.4fr) minmax(220px,1fr);gap:22px;align-items:center}.home-impact-summary img{display:block;width:100%;height:auto;border:1px solid #d5e2e6}.home-impact-summary .home-impact-counts{display:flex;gap:20px}.home-impact-summary strong{display:block;font-size:1.7rem;color:#21667b}.home-impact-summary small{color:#526871}@media(max-width:650px){.home-impact-summary .home-impact-grid{grid-template-columns:1fr}}</style>',
    '<h2>Recent reported impacts</h2><p>Past 30 days &middot; ',esc(impact_synopsis_date_label(substr(c$window$start,1,10))),' &ndash; ',esc(impact_synopsis_date_label(date)),
    ' <small>(12 UTC endpoints; end excluded)</small></p><div class="home-impact-grid"><a href="',relative,'/summary.png" target="_blank" rel="noopener" aria-label="Open full-resolution 30-day impact map"><img src="',relative,'/preview.png" width="960" height="720" loading="lazy" alt="30-day storm-report and wildfire summary ending ',esc(date),'"></a>',
    '<div><div class="home-impact-counts"><p><strong>',esc(reports),'</strong> available storm reports</p><p><strong>',esc(fires),'</strong> wildfire discoveries</p></div><p><small>Reports: ',
    if(c$reports$complete)'complete'else'PARTIAL / UNAVAILABLE',' &middot; Wildfire coverage: ',if(c$fires$complete)'available'else'UNAVAILABLE','</small></p>',
    '<p><a href="',relative,'/summary.png" target="_blank" rel="noopener">Open full-resolution map</a></p><p><a href="',relative,'/summary.png" download>Download PNG</a> &middot; <a href="',explorer,'">Explore records</a></p><small>Fire sizes are latest reported acres, not 30-day burned area. Missing coverage is not zero.</small></div></div></section>')
}
home_daily_normalize_html <- function(x) {
  # Quarto adds heading anchors, expands boolean attributes and decodes entities.
  # Normalize only those presentation changes; keep content/count/link comparison exact.
  x<-enc2utf8(x)
  for(pair in list(c('<h2 class="anchored">','<h2>'),c(' download=""',' download'),
    c('&middot;','\u00b7'),c('&ndash;','\u2013')))x<-gsub(pair[1L],pair[2L],x,fixed=TRUE)
  x
}
stage_home_impact_daily <- function(destination,root=".",case_builder=home_daily_case,renderer=home_static_figure) {
  if(!home_daily_enabled())return(invisible(NULL))
  synopsis_daily_guard(destination)
  started<-proc.time()[["elapsed"]];p<-home_daily_paths(destination,root);dir.create(p$directory,recursive=TRUE,showWarnings=FALSE)
  synopsis<-readRDS(synopsis_publication_paths(destination,root)$pending)
  if(synopsis$status!="READY"||length(synopsis$date)!=1L||is.na(as.Date(synopsis$date)))stop("Home impacts require a READY matching climate cutoff.")
  x<-case_builder(synopsis$date,root);c<-x$case
  stopifnot(x$requests==0L,c$window$date==synopsis$date,c$window$days==30L,!c$partial_demo)
  code<-file.path(root,c("R/home-impact-daily.R","R/home-impact-static-pilot.R","R/conditions-synopsis-impacts-daily.R","R/conditions-synopsis-impacts-pilot.R"))
  code<-code[file.exists(code)]
  signature<-substr(digest::digest(list(case=c,code=unname(tools::md5sum(code))),algo="sha256"),1L,20L)
  relative<-paste0("assets/home-impacts/",c$window$date,"-",signature)
  target<-file.path(root,"site",relative);seal_path<-file.path(target,"release.json")
  reused<-file.exists(seal_path)
  if(reused) {
    seal<-impact_synopsis_read(seal_path)
    for(f in seal$files)if(!file.exists(file.path(target,f$path))||unname(tools::md5sum(file.path(target,f$path)))!=f$md5)stop("Existing Home impact asset changed; publication stopped.")
  } else {
    dir.create(target,recursive=TRUE,showWarnings=FALSE)
    renderer(c,file.path(target,"summary.png"),review=FALSE)
    renderer(c,file.path(target,"preview.png"),thumbnail=TRUE,review=FALSE)
    for(fire in c(FALSE,TRUE))utils::write.csv(home_static_table(c,fire),file.path(target,if(fire)"fires.csv"else"reports.csv"),row.names=FALSE)
    files<-c("summary.png","preview.png","fires.csv","reports.csv")
    jsonlite::write_json(list(date=c$window$date,days=30L,status=if(c$reports$complete&&c$fires$complete)"READY"else"PARTIAL",
      files=lapply(files,function(f)list(path=f,md5=unname(tools::md5sum(file.path(target,f)))))),seal_path,auto_unbox=TRUE,pretty=TRUE)
  }
  fragment<-home_daily_fragment(c,relative)
  include<-file.path(root,"site/pages/_home-impact-content.qmd")
  writeLines(c('```{=html}',enc2utf8(fragment),'```'),include,useBytes=TRUE)
  index_path<-file.path(root,"site/index.qmd");index<-paste(readLines(index_path,warn=FALSE,encoding="UTF-8"),collapse="\n")
  index<-gsub('(?s)<!-- BEGIN HOME IMPACT SUMMARY -->.*?<!-- END HOME IMPACT SUMMARY -->\\s*','',index,perl=TRUE)
  if(length(gregexpr("## Synopsis",index,fixed=TRUE)[[1L]])!=1L||!grepl("## Synopsis",index,fixed=TRUE))stop("Home insertion point changed.")
  block<-'<!-- BEGIN HOME IMPACT SUMMARY -->\n{{< include pages/_home-impact-content.qmd >}}\n<!-- END HOME IMPACT SUMMARY -->\n\n'
  writeLines(enc2utf8(sub("## Synopsis",paste0(block,"## Synopsis"),index,fixed=TRUE)),index_path,useBytes=TRUE)
  assets<-c(list.files(target,full.names=TRUE),include)
  inputs<-rbind(x$inputs,data.frame(path=code,md5=unname(tools::md5sum(code))))
  pending<-list(destination=destination,date=c$window$date,days=30L,status=if(c$reports$complete&&c$fires$complete)"READY"else"PARTIAL",
    case=c,relative=relative,fragment=fragment,requests=0L,reused=reused,seconds=proc.time()[["elapsed"]]-started,inputs=inputs,
    files=data.frame(path=substring(gsub("\\","/",assets,fixed=TRUE),nchar(gsub("\\","/",file.path(root,"site"),fixed=TRUE))+2L),md5=unname(tools::md5sum(assets))))
  saveRDS(pending,p$pending)
  utils::write.csv(data.frame(status=pending$status,date=pending$date,days=30L,reports=c$reports$count,reports_complete=c$reports$complete,
    wildfire_discoveries=c$fires$count,wildfire_complete=c$fires$complete,requests=0L,reused=reused,seconds=pending$seconds),p$status,row.names=FALSE)
  message("Home impact summary: ",pending$status," through ",pending$date,"; 0 requests; ",round(pending$seconds,2),"s; ",if(reused)"assets reused"else"figures built")
  invisible(pending)
}
validate_home_impact_daily <- function(output_dir,destination,root=".") {
  if(!home_daily_enabled())return(invisible(NULL))
  synopsis_daily_guard(destination);p<-home_daily_paths(destination,root);m<-readRDS(p$pending)
  stopifnot(m$destination==destination,m$days==30L,m$requests==0L)
  for(i in seq_len(nrow(m$inputs)))if(!file.exists(m$inputs$path[i])||unname(tools::md5sum(m$inputs$path[i]))!=m$inputs$md5[i])stop("Home impact input changed before publication.")
  for(i in seq_len(nrow(m$files))) {
    source<-file.path(root,"site",m$files$path[i])
    rendered<-if(startsWith(m$files$path[i],"pages/"))source else file.path(output_dir,m$files$path[i])
    if(!file.exists(source)||!file.exists(rendered)||any(unname(tools::md5sum(c(source,rendered)))!=m$files$md5[i]))stop("Missing or modified Home impact publication asset.")
  }
  home<-paste(readLines(file.path(output_dir,"index.html"),encoding="UTF-8",warn=FALSE),collapse="\n")
  if(!grepl(home_daily_normalize_html(m$fragment),home_daily_normalize_html(home),fixed=TRUE))stop("Rendered Home impact summary differs from staged content.")
  synopsis<-readRDS(synopsis_publication_paths(destination,root)$pending)
  if(!identical(synopsis$date,m$date))stop("Home impact and climate cutoffs differ.")
  invisible(m)
}
commit_home_impact_daily <- function(destination,root=".") {
  if(!home_daily_enabled())return(invisible(NULL))
  m<-validate_home_impact_daily(file.path(root,"site/_site"),destination,root)
  p<-home_daily_paths(destination,root);m$published_utc<-format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC")
  m$publication_date<-as.character(as.Date(Sys.time(),tz="America/Phoenix"))
  synopsis_daily_save_success(m,p$success)
  invisible(m)
}
