# Portable, isolated synopsis trial. No operational cache import or site writes.
.synopsis_stage_sources<-Filter(function(x)is.character(x)&&length(x)==1L&&grepl("conditions-synopsis-impacts-staging[.]R$",x),lapply(sys.frames(),function(f)f$ofile))
source(file.path(dirname(tail(.synopsis_stage_sources,1)[[1]]),"conditions-synopsis-impacts-integration.R"),local=TRUE)
rm(.synopsis_stage_sources)

synopsis_stage_hash <- function(path) digest::digest(file=path,algo="sha256",serialize=FALSE)
synopsis_stage_link <- function(path) {x<-Sys.readlink(path);any(!is.na(x)&nzchar(x))}
synopsis_stage_safe <- function(path) is.character(path)&&length(path)==1L&&
  grepl("^[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)*$",path)&&
  !any(strsplit(path,"/",fixed=TRUE)[[1L]]%in%c(".",".."))
synopsis_stage_guard <- function(destination=Sys.getenv("SWC_S3_DESTINATION"),state=Sys.getenv("SWC_PRODUCTION_STATE_DIR")) {
  if(!identical(destination,"s3://cales-climate-reports/climate/watch-staging/")||
     !identical(state,"/home/crimmins/.local/state/swclimatewatch-staging"))
    stop("Synopsis trial requires the exact staging destination and state directory.")
  invisible(TRUE)
}
synopsis_stage_copy <- function(from,to) {
  if(synopsis_stage_link(from))stop("Links are not portable trial files.")
  dir.create(dirname(to),recursive=TRUE,showWarnings=FALSE)
  if(!file.copy(from,to,overwrite=FALSE))stop("Cannot copy trial file: ",from)
}
synopsis_stage_references <- function(html) {
  matches<-regmatches(html,gregexpr('(?:href|src)="[^"]+"',html,perl=TRUE))[[1L]]
  refs<-sub('^[^=]+="|"$','',matches);refs<-sub('"$','',refs)
  refs<-refs[!grepl("^[A-Za-z][A-Za-z0-9+.-]*:",refs)]
  unique(sub("[?#].*$","",refs[nzchar(sub("[?#].*$","",refs))]))
}
synopsis_stage_closure <- function(directory,starts="index.html") {
  root<-normalizePath(directory,winslash="/",mustWork=TRUE);pending<-starts;found<-character()
  while(length(pending)) {
    relative<-pending[1L];pending<-pending[-1L]
    if(relative%in%found)next
    if(!synopsis_stage_safe(relative)||!grepl("[.](html|json|csv|png)$",relative))stop("Unexpected browser resource: ",relative)
    path<-file.path(root,relative)
    if(!file.exists(path)||dir.exists(path)||synopsis_stage_link(path))stop("Missing or unsafe browser resource: ",relative)
    found<-c(found,relative)
    if(endsWith(relative,".html"))for(ref in synopsis_stage_references(synopsis_integration_read_html(path))) {
      target<-normalizePath(file.path(dirname(path),ref),winslash="/",mustWork=TRUE)
      if(!startsWith(target,paste0(root,"/")))stop("Trial link escapes the release: ",ref)
      pending<-c(pending,substring(target,nchar(root)+2L))
    }
    if(length(found)>1500L)stop("Trial exceeds the 1500-file limit.")
  }
  unique(found)
}
validate_synopsis_staging_viewer <- function(directory) {
  m<-impact_synopsis_read(file.path(directory,"synopsis-staging-release.json"))
  stopifnot(identical(m$kind,"isolated-synopsis-impact-trial"),m$schema_version==1L,
    isTRUE(m$validated_on_laptop),grepl("^[a-f0-9]{40}$",m$commit),length(m$history)==7L)
  paths<-vapply(m$files,`[[`,character(1),"path")
  if(any(!vapply(paths,synopsis_stage_safe,logical(1)))||anyDuplicated(tolower(paths)))stop("Unsafe or duplicate trial paths.")
  for(f in m$files) {
    path<-file.path(directory,f$path)
    if(!file.exists(path)||dir.exists(path)||synopsis_stage_link(path)||file.info(path)$size!=f$bytes||synopsis_stage_hash(path)!=f$sha256)
      stop("Portable trial file missing or changed: ",f$path)
  }
  history_dates<-vapply(m$history,`[[`,character(1),"date")
  stopifnot(identical(history_dates,synopsis_history_dates(m$latest)))
  for(h in m$history) {
    if(h$status=="UNAVAILABLE")next
    stopifnot(is.character(h$path),h$path%in%paths)
    html<-synopsis_integration_read_html(file.path(directory,h$path))
    stopifnot(grepl(paste0("Saved local reconstruction for ",h$date),html,fixed=TRUE),
      grepl("not a previously published daily synopsis",html,fixed=TRUE))
  }
  closure<-synopsis_stage_closure(directory,c("index.html","history.csv"))
  stopifnot(setequal(closure,paths))
  summary<-data.frame(status="PASS",files=length(paths),history_dates=length(history_dates),
    saved=sum(vapply(m$history,function(h)h$status!="UNAVAILABLE",logical(1))),bytes=sum(vapply(m$files,`[[`,numeric(1),"bytes")))
  print(summary,row.names=FALSE);invisible(m)
}

prepare_synopsis_staging_viewer <- function(source,output,commit,.validate=validate_synopsis_impacts_integration) {
  .validate(source)
  if(!grepl("^[a-f0-9]{40}$",commit))stop("Supply the full committed laptop hash.")
  model<-readRDS(file.path(source,"integration-model.rds"))
  if(nrow(model$history)!=7L)stop("Build and review the seven-day history before exporting.")
  if(dir.exists(output))stop("Choose a new staging work directory.")
  paths<-synopsis_stage_closure(source,c("index.html","history.csv"))
  if(sum(file.info(file.path(source,paths))$size)>60e6)stop("Portable trial exceeds 60 MB.")
  for(path in paths)synopsis_stage_copy(file.path(source,path),file.path(output,path))
  # Browser evidence is public source material; local build paths are not needed.
  for(path in paths[endsWith(paths,"evidence.json")]) {
    x<-impact_synopsis_read(file.path(output,path))
    jsonlite::write_json(list(kind="synopsis-impact-evidence",cases=x$cases),file.path(output,path),
      auto_unbox=TRUE,pretty=TRUE,null="null",na="null")
  }
  release<-list(kind="isolated-synopsis-impact-trial",schema_version=1L,validated_on_laptop=TRUE,
    commit=commit,latest=model$latest,created_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),
    history=lapply(seq_len(nrow(model$history)),function(i)as.list(model$history[i,])),
    files=lapply(paths,function(p)list(path=p,bytes=unname(file.info(file.path(output,p))$size),sha256=synopsis_stage_hash(file.path(output,p)))))
  jsonlite::write_json(release,file.path(output,"synopsis-staging-release.json"),auto_unbox=TRUE,pretty=TRUE,null="null",na="null")
  validate_synopsis_staging_viewer(output)
  invisible(output)
}

export_synopsis_staging <- function(source="data/diagnostics/synopsis-impacts-integration",
    output="data/diagnostics/synopsis-impacts-transfer/swc-synopsis-impacts-trial.tar.gz") {
  output_dir<-impact_synopsis_output(dirname(output));output<-file.path(output_dir,basename(output))
  commit<-trimws(system2("git",c("rev-parse","HEAD"),stdout=TRUE))
  selection<-readLines("scripts/synopsis-impacts-staging-files.txt",warn=FALSE)
  tracked<-system2("git",c("ls-files","--",shQuote(selection)),stdout=TRUE)
  if(!setequal(tracked,selection)||system2("git",c("diff","--quiet","HEAD","--",shQuote(selection)))!=0L)
    stop("Commit the selected synopsis files before exporting the trial.")
  work<-tempfile("export-",tmpdir=output_dir);dir.create(work)
  on.exit(unlink(work,recursive=TRUE),add=TRUE)
  prepare_synopsis_staging_viewer(source,file.path(work,"viewer"),commit)
  files<-list.files(file.path(work,"viewer"),recursive=TRUE,full.names=FALSE)
  if(file.exists(output)) {
    previous<-paste0(output,"-previous-",format(Sys.time(),"%Y%m%dT%H%M%S"))
    if(file.exists(previous)||!file.rename(output,previous))stop("Cannot preserve previous transfer bundle.")
    if(file.exists(paste0(output,".sha256")))file.rename(paste0(output,".sha256"),paste0(previous,".sha256"))
  }
  old<-setwd(work);on.exit(setwd(old),add=TRUE)
  utils::tar(output,paste0("viewer/",files),compression="gzip",tar="internal")
  setwd(old)
  writeBin(charToRaw(paste0(paste(synopsis_stage_hash(output),basename(output),sep="  "),"\n")),paste0(output,".sha256"))
  print(data.frame(status="READY",bundle=output,bytes=file.info(output)$size,commit=commit),row.names=FALSE)
  invisible(output)
}

# Read only regular USTAR files into a bounded private workspace. Reject links,
# absolute/traversal names, duplicate paths and oversized decompressed archives.
synopsis_stage_unpack <- function(bundle,directory) {
  input<-gzfile(bundle,"rb");on.exit(close(input),add=TRUE)
  used<-0;paths<-character()
  field<-function(x){zero<-which(x==as.raw(0));if(length(zero))x<-head(x,zero[1]-1L);rawToChar(x)}
  octal<-function(x){x<-trimws(field(x));if(!grepl("^[0-7]+$",x))stop("Invalid tar size/checksum.");strtoi(x,8L)}
  repeat {
    header<-readBin(input,"raw",n=512L)
    if(length(header)!=512L)stop("Truncated tar header.")
    if(all(header==as.raw(0))) {
      tail<-readBin(input,"raw",n=512L)
      if(length(tail)!=512L||any(tail!=as.raw(0)))stop("Invalid tar end marker.")
      break
    }
    checksum<-octal(header[149:156]);test<-header;test[149:156]<-as.raw(32)
    if(sum(as.integer(test))!=checksum)stop("Tar header checksum mismatch.")
    if(!as.integer(header[157])%in%c(0L,48L))stop("Only regular files are allowed in the trial bundle.")
    name<-field(header[1:100]);prefix<-field(header[346:500])
    if(nzchar(prefix))name<-paste(prefix,name,sep="/")
    if(!synopsis_stage_safe(name)||!startsWith(name,"viewer/")||tolower(name)%in%tolower(paths))stop("Unsafe or duplicate tar path.")
    size<-octal(header[125:136]);used<-used+size
    if(!is.finite(size)||size<0||used>64e6||length(paths)>=1501L)stop("Trial bundle exceeds size/file limits.")
    bytes<-readBin(input,"raw",n=size)
    if(length(bytes)!=size)stop("Truncated tar data.")
    padding<-(512L-size%%512L)%%512L
    if(length(readBin(input,"raw",n=padding))!=padding)stop("Truncated tar padding.")
    path<-file.path(directory,name);dir.create(dirname(path),recursive=TRUE,showWarnings=FALSE);writeBin(bytes,path)
    paths<-c(paths,name)
  }
  paths
}
import_synopsis_staging <- function(bundle,root="data/diagnostics/synopsis-impacts-staging") {
  synopsis_stage_guard()
  sidecar<-paste0(bundle,".sha256")
  if(!file.exists(bundle)||!file.exists(sidecar))stop("Transfer bundle and .sha256 file are required.")
  expected<-strsplit(trimws(readLines(sidecar,n=1L)),"[[:space:]]+")[[1L]][1L]
  if(!grepl("^[a-f0-9]{64}$",expected)||synopsis_stage_hash(bundle)!=expected)stop("Transfer checksum mismatch.")
  root<-impact_synopsis_output(root);release<-file.path(root,"releases",substr(expected,1,16))
  if(!dir.exists(release)) {
    work<-tempfile("import-",tmpdir=root);dir.create(work);on.exit(unlink(work,recursive=TRUE),add=TRUE)
    entries<-synopsis_stage_unpack(bundle,work)
    manifest<-validate_synopsis_staging_viewer(file.path(work,"viewer"))
    if(!setequal(entries,c("viewer/synopsis-staging-release.json",paste0("viewer/",vapply(manifest$files,`[[`,character(1),"path")))))stop("Unlisted bundle entries.")
    dir.create(dirname(release),recursive=TRUE,showWarnings=FALSE)
    if(!file.rename(file.path(work,"viewer"),release))stop("Could not finalize private staging release.")
  }
  manifest<-validate_synopsis_staging_viewer(release)
  head<-trimws(system2("git",c("rev-parse","HEAD"),stdout=TRUE))
  if(manifest$commit!=head)stop("Bundle commit differs from this VM checkout. Check out the laptop commit first.")
  writeLines(release,file.path(root,"current-release.txt"))
  id<-basename(release)
  writeLines(paste0('<!doctype html><html lang="en"><meta charset="utf-8"><meta http-equiv="refresh" content="0;url=releases/',id,
    '/index.html"><title>Synopsis staging review</title><a href="releases/',id,'/index.html">Open synopsis staging review</a></html>'),file.path(root,"index.html"),useBytes=TRUE)
  message("PASS: imported isolated synopsis trial; no source caches or site files changed.")
  invisible(release)
}
