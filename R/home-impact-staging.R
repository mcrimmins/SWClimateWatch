# Portable static-only trial; no operational source caches or site publication.
.home_stage_source<-Filter(function(x)is.character(x)&&length(x)==1L&&grepl("home-impact-staging[.]R$",x),lapply(sys.frames(),function(f)f$ofile))
.home_stage_dir<-dirname(tail(.home_stage_source,1)[[1L]])
source(file.path(.home_stage_dir,"home-impact-static-pilot.R"),local=TRUE)
source(file.path(.home_stage_dir,"conditions-synopsis-impacts-staging.R"),local=TRUE)
rm(.home_stage_source,.home_stage_dir)

validate_home_impact_staging <- function(directory) {
  m<-impact_synopsis_read(file.path(directory,"impact-summary-release.json"))
  stopifnot(identical(m$kind,"home-impact-static-trial"),m$days==30L,isTRUE(m$validated_on_laptop),
    grepl("^[a-f0-9]{40}$",m$commit),m$entry=="home-preview.html")
  paths<-vapply(m$files,`[[`,character(1),"path")
  if(any(!vapply(paths,synopsis_stage_safe,logical(1)))||anyDuplicated(tolower(paths))||
     any(!grepl("[.](html|png|csv)$",paths)))stop("Unexpected or duplicate static trial file.")
  for(f in m$files) {
    path<-file.path(directory,f$path)
    if(!file.exists(path)||dir.exists(path)||synopsis_stage_link(path)||file.info(path)$size!=f$bytes||synopsis_stage_hash(path)!=f$sha256)
      stop("Static trial file missing or changed: ",f$path)
  }
  stopifnot(setequal(synopsis_stage_closure(directory,c("home-preview.html","index.html")),paths))
  for(i in seq_along(m$cases)) {
    c<-m$cases[[i]];stem<-paste0(c$date,"-",i)
    stopifnot(c$days==30L,all(paste0(stem,c(".png","-preview.png","-reports.csv","-fires.csv"))%in%paths))
    reports<-utils::read.csv(file.path(directory,paste0(stem,"-reports.csv")),stringsAsFactors=FALSE)
    fires<-utils::read.csv(file.path(directory,paste0(stem,"-fires.csv")),stringsAsFactors=FALSE)
    stopifnot(as.integer(reports$value[reports$label=="All available reports"])==c$reports,
      as.integer(fires$value[fires$label=="New wildfire discoveries"])==c$fires)
  }
  print(data.frame(status="PASS",cases=length(m$cases),days=30L,files=length(paths),bytes=sum(vapply(m$files,`[[`,numeric(1),"bytes"))),row.names=FALSE)
  invisible(m)
}
prepare_home_impact_staging <- function(source,output,commit,.validate=validate_home_impact_static_pilot) {
  .validate(source)
  if(!grepl("^[a-f0-9]{40}$",commit))stop("Supply the full laptop commit.")
  if(dir.exists(output))stop("Choose a new private export directory.")
  model<-readRDS(file.path(source,"model.rds"))
  paths<-synopsis_stage_closure(source,c("home-preview.html","index.html"))
  if(sum(file.info(file.path(source,paths))$size)>30e6)stop("Static trial exceeds 30 MB.")
  for(p in paths)synopsis_stage_copy(file.path(source,p),file.path(output,p))
  for(p in paths[endsWith(paths,".html")]) {
    html<-synopsis_integration_read_html(file.path(output,p))
    html<-gsub("https://cales.arizona.edu/climate/watch/","https://cales.arizona.edu/climate/watch-staging/",html,fixed=TRUE)
    writeLines(enc2utf8(html),file.path(output,p),useBytes=TRUE)
  }
  metadata<-list(kind="home-impact-static-trial",schema=1L,days=30L,entry="home-preview.html",commit=commit,
    validated_on_laptop=TRUE,created_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),
    cases=lapply(model$cases,function(c)list(date=c$window$date,days=c$window$days,label=c$label,
      reports=c$reports$count,fires=c$fires$count,reports_complete=c$reports$complete,
      wildfire_complete=c$fires$complete,partial_demo=c$partial_demo)),
    files=lapply(paths,function(p)list(path=p,bytes=unname(file.info(file.path(output,p))$size),sha256=synopsis_stage_hash(file.path(output,p)))))
  jsonlite::write_json(metadata,file.path(output,"impact-summary-release.json"),auto_unbox=TRUE,pretty=TRUE,null="null")
  validate_home_impact_staging(output)
  invisible(output)
}
export_home_impact_staging <- function(source="data/diagnostics/home-impact-static-pilot",
    output="data/diagnostics/home-impact-transfer/swc-home-impact-trial.tar.gz") {
  selection<-readLines("scripts/home-impact-staging-files.txt",warn=FALSE)
  tracked<-system2("git",c("ls-files","--",shQuote(selection)),stdout=TRUE)
  if(!setequal(tracked,selection)||system2("git",c("diff","--quiet","HEAD","--",shQuote(selection)))!=0L)
    stop("Commit the selected Home impact files before exporting.")
  commit<-trimws(system2("git",c("rev-parse","HEAD"),stdout=TRUE))
  root<-impact_synopsis_output(dirname(output));output<-file.path(root,basename(output))
  work<-tempfile("export-",tmpdir=root);dir.create(work);on.exit(unlink(work,recursive=TRUE),add=TRUE)
  prepare_home_impact_staging(source,file.path(work,"viewer"),commit)
  if(file.exists(output)) {
    previous<-paste0(output,"-previous-",format(Sys.time(),"%Y%m%dT%H%M%S"),"-",Sys.getpid())
    if(file.exists(previous)||!file.rename(output,previous))stop("Cannot preserve previous transfer.")
    if(file.exists(paste0(output,".sha256")))stopifnot(file.rename(paste0(output,".sha256"),paste0(previous,".sha256")))
  }
  paths<-paste0("viewer/",list.files(file.path(work,"viewer"),recursive=TRUE))
  old<-setwd(work);on.exit(setwd(old),add=TRUE)
  utils::tar(output,paths,compression="gzip",tar="internal");setwd(old)
  writeBin(charToRaw(paste0(synopsis_stage_hash(output),"  ",basename(output),"\n")),paste0(output,".sha256"))
  print(data.frame(status="READY",bundle=output,bytes=file.info(output)$size,commit=commit),row.names=FALSE)
  invisible(output)
}
import_home_impact_staging <- function(bundle,root="data/diagnostics/home-impact-staging") {
  synopsis_stage_guard()
  if(!file.exists(bundle)||!file.exists(paste0(bundle,".sha256")))stop("Bundle and .sha256 file required.")
  expected<-strsplit(trimws(readLines(paste0(bundle,".sha256"),n=1L)),"[[:space:]]+")[[1L]][1L]
  if(!grepl("^[a-f0-9]{64}$",expected)||synopsis_stage_hash(bundle)!=expected)stop("Transfer checksum mismatch.")
  root<-impact_synopsis_output(root);release<-file.path(root,"releases",substr(expected,1,16))
  if(!dir.exists(release)) {
    work<-tempfile("import-",tmpdir=root);dir.create(work);on.exit(unlink(work,recursive=TRUE),add=TRUE)
    entries<-synopsis_stage_unpack(bundle,work)
    m<-validate_home_impact_staging(file.path(work,"viewer"))
    if(!setequal(entries,c("viewer/impact-summary-release.json",paste0("viewer/",vapply(m$files,`[[`,character(1),"path")))))stop("Unlisted trial entries.")
    dir.create(dirname(release),recursive=TRUE,showWarnings=FALSE)
    if(!file.rename(file.path(work,"viewer"),release))stop("Cannot finalize private trial release.")
  }
  m<-validate_home_impact_staging(release)
  head<-trimws(system2("git",c("rev-parse","HEAD"),stdout=TRUE))
  if(m$commit!=head)stop("Bundle commit differs from VM checkout.")
  writeLines(release,file.path(root,"current-release.txt"))
  id<-basename(release)
  writeLines(paste0('<!doctype html><html lang="en"><meta charset="utf-8"><meta http-equiv="refresh" content="0;url=releases/',id,'/home-preview.html"><title>Home impact summary trial</title><a href="releases/',id,'/home-preview.html">Open review</a></html>'),file.path(root,"index.html"),useBytes=TRUE)
  invisible(release)
}
