# Opt-in regional Home curves from cached PRISM; no downloads.
.regional_daily_source<-Filter(function(x)is.character(x)&&length(x)==1L&&grepl("regional-precipitation-daily[.]R$",x),lapply(sys.frames(),function(f)f$ofile))
.regional_daily_dir<-dirname(tail(.regional_daily_source,1)[[1L]])
for(.regional_daily_module in c("regional-precipitation-progression.R","home-impact-daily.R"))source(file.path(.regional_daily_dir,.regional_daily_module),local=TRUE)
rm(.regional_daily_source,.regional_daily_dir,.regional_daily_module)

regional_daily_enabled <- function()identical(tolower(Sys.getenv("SWC_REGIONAL_PRECIPITATION","false")),"true")
regional_daily_paths <- function(destination,root=".") {
  d<-file.path(root,"data/diagnostics/regional-precipitation-daily",substr(digest::digest(destination,algo="sha256"),1,12))
  list(directory=d,pending=file.path(d,"pending.rds"),success=file.path(d,"last-success.rds"),status=file.path(d,"workflow-status.csv"))
}
regional_daily_due <- function(destination,today=Sys.Date(),root=".") {
  synopsis_daily_guard(destination);p<-regional_daily_paths(destination,root)
  if(!file.exists(p$success))return(TRUE)
  !identical(readRDS(p$success)$publication_date,as.character(today))
}
regional_daily_model <- function(date,root=".",cache_dir) {
  if(normalizePath(root,winslash="/",mustWork=TRUE)!=normalizePath(".",winslash="/",mustWork=TRUE))stop("Build regional summaries from the project root.")
  dir.create(cache_dir,recursive=TRUE,showWarnings=FALSE)
  progress_prepare_daily(cache_dir,cutoff=date)
}
regional_daily_status <- function(model,payload) {
  okay<-all(vapply(payload$views,function(v)all(v$reference$n>=24L),logical(1)))
  year<-max(model$review_years)
  for(region in c("AZNM","AZ","NM"))for(season in names(acis_precipitation_seasons)) {
    c<-progress_curve(model$daily,region,season,year,model$cutoff)
    if(any(!is.finite(c$cumulative[c$available])))okay<-FALSE
  }
  if(okay)"READY"else"PARTIAL"
}
regional_daily_fragment <- function(date,relative,status) {
  paste0('<section class="home-regional-precipitation" data-regional-precipitation-date="',date,'" data-regional-precipitation-status="',status,'">',
    '<h2>Regional precipitation progression</h2><p>Water-year and seasonal precipitation &middot; through ',date,
    if(status=="PARTIAL")' &middot; Some cached coverage is unavailable'else'',
    '</p><iframe id="regional-progression-frame" src="',relative,'/index.html" title="Arizona and New Mexico regional precipitation progression" loading="lazy" style="width:100%;height:850px;border:0;display:block;"></iframe>',
    '<p><a href="',relative,'/index.html" target="_blank" rel="noopener">Open charts full screen</a></p>',
    '<script>(function(){const frame=document.getElementById("regional-progression-frame");window.addEventListener("message",function(e){if(e.source!==frame.contentWindow||e.origin!==location.origin||!e.data||e.data.kind!=="swc-regional-progression-height"||!Number.isFinite(e.data.height)||e.data.height<250||e.data.height>6000)return;frame.style.height=(e.data.height+8)+"px";});})();</script></section>')
}
stage_regional_precipitation_daily <- function(destination,root=".",model_builder=regional_daily_model,renderer=progress_plot) {
  if(!regional_daily_enabled())return(invisible(NULL))
  synopsis_daily_guard(destination)
  started<-proc.time()[["elapsed"]];p<-regional_daily_paths(destination,root);dir.create(p$directory,recursive=TRUE,showWarnings=FALSE)
  synopsis<-readRDS(synopsis_publication_paths(destination,root)$pending)
  if(synopsis$status!="READY"||length(synopsis$date)!=1L||is.na(as.Date(synopsis$date)))stop("Regional precipitation requires a READY matching climate cutoff.")
  model<-model_builder(synopsis$date,root,file.path(p$directory,"summaries"))
  if(!identical(model$cutoff,synopsis$date))stop("Regional precipitation and climate cutoffs differ.")
  payload<-progress_payload(model$daily,model$review_years,model$cutoff,model$reference_years)
  payload$kind<-"regional-precipitation-progression";payload$operational<-TRUE
  status<-regional_daily_status(model,payload)
  code<-file.path(root,c("R/regional-precipitation-daily.R","R/regional-precipitation-progression.R","R/daily-explorer.R","R/acis-station-seasonal-pilot.R","scripts/regional-precipitation-progression.js"))
  code<-code[file.exists(code)]
  inputs<-rbind(model$inputs,data.frame(path=code,md5=unname(tools::md5sum(code))))
  signature<-substr(digest::digest(list(payload=payload,inputs=inputs),algo="sha256"),1,20)
  relative<-paste0("assets/regional-precipitation/",model$cutoff,"-",signature)
  target<-file.path(root,"site",relative);seal_path<-file.path(target,"release.json")
  reused<-file.exists(seal_path)
  if(reused) {
    seal<-impact_synopsis_read(seal_path)
    for(f in seal$files)if(!file.exists(file.path(target,f$path))||unname(tools::md5sum(file.path(target,f$path)))!=f$md5)stop("Existing regional precipitation asset changed; publication stopped.")
  }else{
    dir.create(file.path(target,"figures"),recursive=TRUE,showWarnings=FALSE)
    for(region in c("AZNM","AZ","NM"))for(season in names(acis_precipitation_seasons))renderer(payload,region,season,max(model$review_years),file.path(target,"figures",paste0(region,"-",season,".png")),operational=TRUE)
    utils::write.csv(model$daily,file.path(target,"daily-regional.csv"),row.names=FALSE,na="")
    jsonlite::write_json(payload,file.path(target,"curves.json"),auto_unbox=TRUE,null="null",na="null",digits=8)
    coverage<-do.call(rbind,lapply(names(payload$views),function(key)data.frame(view=key,minimum_reference_seasons=min(payload$views[[key]]$reference$n))))
    utils::write.csv(coverage,file.path(target,"coverage.csv"),row.names=FALSE)
    writeLines(enc2utf8(progress_html(payload,operational=TRUE)),file.path(target,"index.html"),useBytes=TRUE)
    stopifnot(file.copy(file.path(root,"scripts/regional-precipitation-progression.js"),file.path(target,"progression.js")))
    files<-list.files(target,recursive=TRUE)
    jsonlite::write_json(list(date=model$cutoff,status=status,files=lapply(files,function(f)list(path=f,md5=unname(tools::md5sum(file.path(target,f)))))),seal_path,auto_unbox=TRUE,pretty=TRUE)
  }
  fragment<-regional_daily_fragment(model$cutoff,relative,status)
  include<-file.path(root,"site/pages/_regional-precipitation-content.qmd")
  writeLines(c('```{=html}',enc2utf8(fragment),'```'),include,useBytes=TRUE)
  index_path<-file.path(root,"site/index.qmd");index<-paste(readLines(index_path,warn=FALSE,encoding="UTF-8"),collapse="\n")
  index<-gsub('(?s)<!-- BEGIN REGIONAL PRECIPITATION -->.*?<!-- END REGIONAL PRECIPITATION -->\\s*','',index,perl=TRUE)
  if(length(gregexpr("## Synopsis",index,fixed=TRUE)[[1]])!=1L||!grepl("## Synopsis",index,fixed=TRUE))stop("Home insertion point changed.")
  block<-'<!-- BEGIN REGIONAL PRECIPITATION -->\n{{< include pages/_regional-precipitation-content.qmd >}}\n<!-- END REGIONAL PRECIPITATION -->\n\n'
  writeLines(enc2utf8(sub("## Synopsis",paste0(block,"## Synopsis"),index,fixed=TRUE)),index_path,useBytes=TRUE)
  assets<-c(list.files(target,recursive=TRUE,full.names=TRUE),include)
  pending<-list(destination=destination,date=model$cutoff,status=status,payload=payload,relative=relative,fragment=fragment,
    requests=0L,reused=reused,files_built=model$built,files_reused=model$reused,seconds=proc.time()[["elapsed"]]-started,inputs=inputs,
    files=data.frame(path=substring(gsub("\\","/",assets,fixed=TRUE),nchar(gsub("\\","/",file.path(root,"site"),fixed=TRUE))+2L),md5=unname(tools::md5sum(assets))))
  saveRDS(pending,p$pending)
  utils::write.csv(data.frame(status=status,cutoff=model$cutoff,requests=0L,reused=reused,files_built=model$built,files_reused=model$reused,seconds=pending$seconds),p$status,row.names=FALSE)
  message("Regional precipitation: ",status," through ",model$cutoff,"; 0 requests; ",round(pending$seconds,2),"s.")
  invisible(pending)
}
validate_regional_precipitation_daily <- function(output_dir,destination,root=".") {
  if(!regional_daily_enabled())return(invisible(NULL))
  synopsis_daily_guard(destination);m<-readRDS(regional_daily_paths(destination,root)$pending)
  stopifnot(m$destination==destination,m$requests==0L,m$date==readRDS(synopsis_publication_paths(destination,root)$pending)$date)
  for(i in seq_len(nrow(m$inputs)))if(!file.exists(m$inputs$path[i])||unname(tools::md5sum(m$inputs$path[i]))!=m$inputs$md5[i])stop("Regional precipitation input changed before publication.")
  for(i in seq_len(nrow(m$files))) {
    source<-file.path(root,"site",m$files$path[i]);rendered<-if(startsWith(m$files$path[i],"pages/"))source else file.path(output_dir,m$files$path[i])
    if(!file.exists(source)||!file.exists(rendered)||any(unname(tools::md5sum(c(source,rendered)))!=m$files$md5[i]))stop("Missing or modified regional precipitation publication asset.")
  }
  home<-paste(readLines(file.path(output_dir,"index.html"),warn=FALSE,encoding="UTF-8"),collapse="\n")
  if(!grepl(home_daily_normalize_html(m$fragment),home_daily_normalize_html(home),fixed=TRUE))stop("Rendered regional precipitation Home section differs.")
  invisible(m)
}
commit_regional_precipitation_daily <- function(destination,root=".") {
  if(!regional_daily_enabled())return(invisible(NULL))
  m<-validate_regional_precipitation_daily(file.path(root,"site/_site"),destination,root)
  m$published_utc<-format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC")
  m$publication_date<-as.character(as.Date(Sys.time(),tz="America/Phoenix"))
  synopsis_daily_save_success(m,regional_daily_paths(destination,root)$success)
  invisible(m)
}
