# Portable snapshot trial. Does not import operational caches or change the site.
.regional_stage_source<-Filter(function(x)is.character(x)&&length(x)==1L&&grepl("regional-precipitation-staging[.]R$",x),lapply(sys.frames(),function(f)f$ofile))
.regional_stage_dir<-dirname(tail(.regional_stage_source,1)[[1L]])
source(file.path(.regional_stage_dir,"regional-precipitation-progression.R"),local=TRUE)
source(file.path(.regional_stage_dir,"conditions-synopsis-impacts-staging.R"),local=TRUE)
rm(.regional_stage_source,.regional_stage_dir)

regional_stage_files <- function() c("index.html","progression.js","daily-regional.csv","curves.json","coverage.csv","build-summary.csv",
  paste0("figures/",as.vector(outer(c("AZNM","AZ","NM"),names(acis_precipitation_seasons),paste,sep="-")),".png"))

validate_regional_precipitation_staging <- function(directory) {
  m<-impact_synopsis_read(file.path(directory,"regional-staging-release.json"))
  stopifnot(identical(m$kind,"regional-precipitation-snapshot-trial"),m$schema==1L,
    isTRUE(m$validated_on_laptop),grepl("^[a-f0-9]{40}$",m$commit),m$requests==0L,
    identical(unlist(m$reference_years),1991:2020),length(m$review_years)>0L)
  paths<-vapply(m$files,`[[`,character(1),"path")
  if(anyDuplicated(tolower(paths))||!setequal(paths,regional_stage_files())||
     any(!vapply(paths,synopsis_stage_safe,logical(1))))stop("Unexpected regional trial files.")
  for(f in m$files) {
    path<-file.path(directory,f$path)
    if(!file.exists(path)||dir.exists(path)||synopsis_stage_link(path)||file.info(path)$size!=f$bytes||synopsis_stage_hash(path)!=f$sha256)
      stop("Regional trial file missing or changed: ",f$path)
  }
  daily<-utils::read.csv(file.path(directory,"daily-regional.csv"),stringsAsFactors=FALSE)
  stopifnot(identical(names(daily),c("date","region","mean","coverage")),
    !anyDuplicated(paste(daily$date,daily$region)),setequal(unique(daily$region),c("AZNM","AZ","NM")),
    all(!is.na(as.Date(daily$date))),all(daily$date<=m$cutoff),
    all(is.finite(daily$coverage)&daily$coverage>=0&daily$coverage<=1+1e-10),
    all(is.na(daily$mean)|(is.finite(daily$mean)&daily$mean>=0&daily$mean<=100)),
    all(is.na(daily$mean[daily$coverage<.95])))
  payload<-progress_payload(daily,unlist(m$review_years),m$cutoff,unlist(m$reference_years))
  expected<-as.character(jsonlite::toJSON(payload,auto_unbox=TRUE,null="null",na="null",digits=8))
  actual<-impact_synopsis_read(file.path(directory,"curves.json"))
  stopifnot(identical(expected,as.character(jsonlite::toJSON(actual,auto_unbox=TRUE,null="null",na="null",digits=8))),
    synopsis_stage_hash(file.path(directory,"progression.js"))==synopsis_stage_hash("scripts/regional-precipitation-progression.js"))
  # Reconstruct embedded data and methods too; trim only the writeLines newline.
  html<-paste(readLines(file.path(directory,"index.html"),warn=FALSE,encoding="UTF-8"),collapse="\n")
  stopifnot(identical(html,enc2utf8(progress_html(payload))))
  coverage<-utils::read.csv(file.path(directory,"coverage.csv"),stringsAsFactors=FALSE)
  stopifnot(setequal(coverage$view,names(payload$views)))
  for(i in seq_len(nrow(coverage))) {
    n<-payload$views[[coverage$view[i]]]$reference$n
    stopifnot(coverage$minimum_reference_seasons[i]==min(n),coverage$endpoint_reference_seasons[i]==tail(n,1L))
  }
  summary<-utils::read.csv(file.path(directory,"build-summary.csv"),stringsAsFactors=FALSE)
  stopifnot(nrow(summary)==1L,summary$requests==0L,summary$cutoff==m$cutoff,summary$regions==3L,summary$seasons==3L)
  print(data.frame(status="PASS",cutoff=m$cutoff,views=length(payload$views),years=length(m$review_years),
    files=length(paths),requests=0L,bytes=sum(vapply(m$files,`[[`,numeric(1),"bytes"))),row.names=FALSE)
  invisible(m)
}

prepare_regional_precipitation_staging <- function(source,output,commit,.validate=validate_regional_precipitation_progression) {
  .validate(source)
  if(length(commit)!=1L||!grepl("^[a-f0-9]{40}$",commit))stop("Supply the full laptop commit.")
  if(dir.exists(output))stop("Choose a new private export directory.")
  model<-readRDS(file.path(source,"model.rds"));paths<-regional_stage_files()
  sizes<-file.info(file.path(source,paths))$size
  if(anyNA(sizes)||sum(sizes)>30e6)stop("Regional trial missing files or exceeds 30 MB.")
  for(p in paths)synopsis_stage_copy(file.path(source,p),file.path(output,p))
  m<-list(kind="regional-precipitation-snapshot-trial",schema=1L,commit=commit,validated_on_laptop=TRUE,
    cutoff=model$cutoff,review_years=as.list(model$review_years),reference_years=as.list(model$reference_years),requests=0L,
    created_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),
    files=lapply(paths,function(p)list(path=p,bytes=unname(file.info(file.path(output,p))$size),sha256=synopsis_stage_hash(file.path(output,p)))))
  jsonlite::write_json(m,file.path(output,"regional-staging-release.json"),auto_unbox=TRUE,pretty=TRUE,null="null")
  validate_regional_precipitation_staging(output)
  invisible(output)
}

export_regional_precipitation_staging <- function(source="data/diagnostics/regional-precipitation-progression",
    output="data/diagnostics/regional-precipitation-transfer/swc-regional-precipitation-trial.tar.gz") {
  selection<-readLines("scripts/regional-precipitation-staging-files.txt",warn=FALSE)
  tracked<-system2("git",c("ls-files","--",shQuote(selection)),stdout=TRUE)
  if(!setequal(tracked,selection)||system2("git",c("diff","--quiet","HEAD","--",shQuote(selection)))!=0L)
    stop("Commit the selected regional precipitation files before exporting.")
  commit<-trimws(system2("git",c("rev-parse","HEAD"),stdout=TRUE))
  root<-impact_synopsis_output(dirname(output));output<-file.path(root,basename(output))
  work<-tempfile("export-",tmpdir=root);dir.create(work);on.exit(unlink(work,recursive=TRUE),add=TRUE)
  prepare_regional_precipitation_staging(source,file.path(work,"viewer"),commit)
  if(file.exists(output)) {
    previous<-paste0(output,"-previous-",format(Sys.time(),"%Y%m%dT%H%M%S"),"-",Sys.getpid())
    if(file.exists(previous)||!file.rename(output,previous))stop("Cannot preserve previous bundle.")
    if(file.exists(paste0(output,".sha256")))stopifnot(file.rename(paste0(output,".sha256"),paste0(previous,".sha256")))
  }
  paths<-paste0("viewer/",c(regional_stage_files(),"regional-staging-release.json"))
  old<-setwd(work);on.exit(setwd(old),add=TRUE)
  utils::tar(output,paths,compression="gzip",tar="internal");setwd(old)
  writeBin(charToRaw(paste0(synopsis_stage_hash(output),"  ",basename(output),"\n")),paste0(output,".sha256"))
  print(data.frame(status="READY",bundle=output,bytes=file.info(output)$size,commit=commit),row.names=FALSE)
  invisible(output)
}

regional_staging_release <- function(root="data/diagnostics/regional-precipitation-staging") {
  release<-readLines(file.path(root,"current-release.txt"),n=1L)
  base<-normalizePath(file.path(root,"releases"),winslash="/",mustWork=TRUE)
  release<-normalizePath(release,winslash="/",mustWork=TRUE)
  if(!startsWith(release,paste0(base,"/"))||!grepl("^[a-f0-9]{16}$",basename(release)))stop("Unsafe regional release pointer.")
  release
}

import_regional_precipitation_staging <- function(bundle,root="data/diagnostics/regional-precipitation-staging") {
  synopsis_stage_guard()
  if(!file.exists(bundle)||!file.exists(paste0(bundle,".sha256")))stop("Bundle and .sha256 file required.")
  expected<-strsplit(trimws(readLines(paste0(bundle,".sha256"),n=1L)),"[[:space:]]+")[[1L]][1L]
  if(!grepl("^[a-f0-9]{64}$",expected)||synopsis_stage_hash(bundle)!=expected)stop("Transfer checksum mismatch.")
  root<-impact_synopsis_output(root);release<-file.path(root,"releases",substr(expected,1,16))
  if(!dir.exists(release)) {
    work<-tempfile("import-",tmpdir=root);dir.create(work);on.exit(unlink(work,recursive=TRUE),add=TRUE)
    entries<-synopsis_stage_unpack(bundle,work)
    if(!setequal(entries,paste0("viewer/",c(regional_stage_files(),"regional-staging-release.json"))))stop("Unlisted regional trial entries.")
    m<-validate_regional_precipitation_staging(file.path(work,"viewer"))
    head<-trimws(system2("git",c("rev-parse","HEAD"),stdout=TRUE))
    if(m$commit!=head)stop("Bundle commit differs from VM checkout.")
    dir.create(dirname(release),recursive=TRUE,showWarnings=FALSE)
    if(!file.rename(file.path(work,"viewer"),release))stop("Cannot finalize private regional release.")
  }
  m<-validate_regional_precipitation_staging(release)
  if(m$commit!=trimws(system2("git",c("rev-parse","HEAD"),stdout=TRUE)))stop("Bundle commit differs from VM checkout.")
  writeLines(release,file.path(root,"current-release.txt"))
  writeLines(paste0('<!doctype html><html lang="en"><meta charset="utf-8"><meta http-equiv="refresh" content="0;url=releases/',basename(release),'/index.html"><title>Regional precipitation trial</title><a href="releases/',basename(release),'/index.html">Open review</a></html>'),file.path(root,"index.html"),useBytes=TRUE)
  invisible(release)
}
