source("R/streamflow-transfer.R")
flood_transfer_safe <- function(path) {
  is.character(path)&&length(path)==1L&&!is.na(path)&&
    grepl("^data/raw/nwps-flood-context/(USGS-[0-9]{8}|regional-inventory)[.]json([.]rds)?$",path)
}
verify_flood_transfer <- function(bundle) {
  bundle<-normalizePath(bundle,winslash="/",mustWork=TRUE)
  expected<-strsplit(readLines(paste0(bundle,".sha256"),warn=FALSE)[1],"[[:space:]]+")[[1]][1]
  if(!grepl("^[a-f0-9]{64}$",expected)||!identical(expected,digest::digest(file=bundle,algo="sha256",serialize=FALSE)))stop("Flood seed checksum mismatch.")
  tar<-streamflow_transfer_tar();entries<-utils::untar(bundle,list=TRUE,tar=tar)
  if(anyDuplicated(entries)||!"flood-transfer.json"%in%entries||!all(vapply(setdiff(entries,"flood-transfer.json"),flood_transfer_safe,logical(1))))stop("Unsafe flood seed archive entries.")
  listing<-system2(tar,c("-tzvf",shQuote(bundle)),stdout=TRUE,stderr=TRUE)
  if((!is.null(attr(listing,"status"))&&attr(listing,"status")!=0L)||length(listing)!=length(entries)||any(!startsWith(listing,"-")))stop("Flood seed must contain regular files only.")
  work<-tempfile("flood-seed-");dir.create(work);utils::untar(bundle,exdir=work,tar=tar)
  m<-jsonlite::read_json(file.path(work,"flood-transfer.json"));paths<-vapply(m$files,`[[`,character(1),"path")
  if(m$schema_version!=1L||!identical(m$kind,"public-nwps-reference-cache")||anyDuplicated(paths)||!setequal(paths,setdiff(entries,"flood-transfer.json")))stop("Invalid flood seed manifest.")
  for(f in m$files){
    if(!flood_transfer_safe(f$path))stop("Unsafe flood cache destination.")
    p<-file.path(work,f$path)
    if(!file.exists(p)||file.info(p)$isdir||file.info(p)$size!=f$bytes||!identical(f$sha256,digest::digest(file=p,algo="sha256",serialize=FALSE)))stop("Modified flood seed file: ",f$path)
  }
  jsons<-paths[endsWith(paths,".json")]
  if(!all(paste0(jsons,".rds")%in%paths)||!all(sub("[.]rds$","",setdiff(paths,jsons))%in%jsons))stop("Incomplete flood cache/checksum pairs.")
  for(p in jsons){
    meta<-readRDS(file.path(work,paste0(p,".rds")))
    if(!identical(meta$sha256,digest::digest(file=file.path(work,p),algo="sha256",serialize=FALSE)))stop("Invalid flood cache marker: ",p)
    if(!is.character(meta$fetched_utc)||length(meta$fetched_utc)!=1L||!grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$",meta$fetched_utc))stop("Invalid flood cache timestamp: ",p)
    if(startsWith(basename(p),"USGS-")){
      id<-sub("[.]json$","",basename(p))
      if(!identical(meta$id,id)||!meta$status%in%c(200L,404L)||!identical(meta$url,paste0("https://api.water.noaa.gov/nwps/v1/gauges/",sub("USGS-","",id,fixed=TRUE))))stop("Invalid flood reference identity: ",p)
    }else if(!startsWith(meta$url,"https://api.water.noaa.gov/nwps/v1/gauges?bbox.xmin="))stop("Invalid NOAA inventory origin.")
  }
  rows<-do.call(rbind,lapply(m$files,as.data.frame,stringsAsFactors=FALSE));attr(rows,"extract_dir")<-work;rows
}
export_flood_transfer <- function() {
  cache<-"data/raw/nwps-flood-context";paths<-sort(list.files(cache,full.names=TRUE))
  if(!length(paths)||!all(vapply(paths,flood_transfer_safe,logical(1))))stop("Expected only public NOAA JSON/checksum pairs in flood cache.")
  source("scripts/load-streamflow-network.R",local=TRUE)
  if(!all(paste0(cache,"/",streamflow_network_sites()$id,".json")%in%paths))stop("Assess all 32 gauges before exporting the flood seed.")
  out<-"data/diagnostics/streamflow-flood-transfer";dir.create(out,recursive=TRUE,showWarnings=FALSE)
  bundle<-file.path(normalizePath(out,winslash="/",mustWork=TRUE),"swc-streamflow-flood-seed.tar.gz")
  work<-tempfile("pack-",tmpdir=out);dir.create(work)
  for(p in paths){dir.create(dirname(file.path(work,p)),recursive=TRUE,showWarnings=FALSE);if(!file.copy(p,file.path(work,p)))stop("Cannot copy flood cache.")}
  jsonlite::write_json(list(schema_version=1L,kind="public-nwps-reference-cache",files=lapply(paths,function(p)list(path=p,bytes=unname(file.info(p)$size),sha256=digest::digest(file=p,algo="sha256",serialize=FALSE)))),file.path(work,"flood-transfer.json"),auto_unbox=TRUE,pretty=TRUE)
  old<-getwd();on.exit(setwd(old),add=TRUE);setwd(work)
  utils::tar(bundle,files=c("flood-transfer.json",paths),compression="gzip",tar=streamflow_transfer_tar(),extra_flags="--format=ustar")
  setwd(old);writeLines(paste(digest::digest(file=bundle,algo="sha256",serialize=FALSE),basename(bundle),sep="  "),paste0(bundle,".sha256"))
  checked<-verify_flood_transfer(bundle)
  print(data.frame(status="VERIFIED",files=nrow(checked),cache_bytes=sum(checked$bytes),package_bytes=file.info(bundle)$size))
  message("Flood seed: ",bundle);invisible(bundle)
}
import_flood_transfer <- function(bundle,apply=FALSE) {
  rows<-verify_flood_transfer(bundle);work<-attr(rows,"extract_dir")
  if(!apply){print(data.frame(status="VERIFIED",files=nrow(rows),bytes=sum(rows$bytes)));return(invisible(rows))}
  source("R/streamflow-staging.R",local=TRUE);streamflow_staging_guard()
  backup<-file.path("data/diagnostics/streamflow-flood-transfer/import-backups",format(Sys.time(),"%Y%m%dT%H%M%S"))
  copied<-0L;reused<-0L
  for(p in rows$path[endsWith(rows$path,".json")]){
    incoming<-readRDS(file.path(work,paste0(p,".rds")))
    existing<-if(file.exists(paste0(p,".rds")))tryCatch(readRDS(paste0(p,".rds")),error=function(e)NULL)else NULL
    valid<-file.exists(p)&&is.list(existing)&&identical(existing$url,incoming$url)&&identical(existing$sha256,digest::digest(file=p,algo="sha256",serialize=FALSE))
    newer<-valid&&is.character(existing$fetched_utc)&&length(existing$fetched_utc)==1L&&!is.na(existing$fetched_utc)&&nzchar(existing$fetched_utc)&&existing$fetched_utc>=incoming$fetched_utc
    if(newer){reused<-reused+2L;next}
    for(f in c(p,paste0(p,".rds"))){
      if(file.exists(f)){b<-file.path(backup,f);dir.create(dirname(b),recursive=TRUE,showWarnings=FALSE);if(!file.copy(f,b))stop("Cannot preserve existing flood cache.")}
      dir.create(dirname(f),recursive=TRUE,showWarnings=FALSE)
      if(!file.copy(file.path(work,f),f,overwrite=TRUE))stop("Cannot import flood cache: ",f)
      copied<-copied+1L
    }
  }
  message("Flood cache import: ",copied," copied; ",reused," newer/identical retained. Differing existing pairs preserved under ",backup)
  invisible(rows)
}
