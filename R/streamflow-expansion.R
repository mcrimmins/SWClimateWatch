# Explicitly isolated 42-gauge staging review. Operational defaults remain 32.
source("R/streamflow-small-watershed.R")
expansion_root <- function() "data/diagnostics/streamflow-expansion"
expansion_hash <- function(f) digest::digest(file=f,algo="sha256",serialize=FALSE)
expansion_read <- function(f) rawToChar(readBin(f,"raw",n=file.info(f)$size))
expansion_review <- function() {
 x<-read.csv("config/streamflow-expansion-review.csv",stringsAsFactors=FALSE)
 stopifnot(nrow(x)==10L,!anyDuplicated(x$id),all(x$decision=="STAGE"),all(x$id%in%small_flow_candidates()$id),!any(x$id%in%streamflow_network_sites()$id))
 x
}
expansion_sites <- function() {
 review<-expansion_review();new<-small_flow_candidates();new<-new[match(review$id,new$id),]
 new$management_note<-review$management_note
 rbind(streamflow_network_sites(),new)
}
expansion_benchmarks <- function(root=small_flow_root()) {
 x<-read.csv(file.path(root,"benchmark-pairs.csv"),stringsAsFactors=FALSE)
 plan<-read.csv(file.path(root,"benchmark-plan.csv"),stringsAsFactors=FALSE)
 ids<-expansion_sites()$id
 if(!setequal(plan$id,ids)||nrow(x)!=3L||!identical(as.integer(x$trial),1:3)||length(unique(x$cutoff))!=1L||
    !all(x$complete&x$warm&x$pass)||!all(x$baseline_gauges==32L&x$expanded_gauges==42L&x$additions==10L)||
    !all(x$baseline_seconds<=60&x$expanded_seconds<=60&x$added_seconds<=15&x$expanded_requests<=60))stop("Three accepted complete warm 32/42-gauge trials and the exact reviewed roster are required.")
 for(i in 1:3)for(group in c("baseline","expanded")){
  g<-read.csv(file.path(root,paste0("trial-",i,"-",group,"-gauges.csv")),stringsAsFactors=FALSE)
  wanted<-if(group=="baseline")streamflow_network_sites()$id else ids
  if(anyDuplicated(g$id)||!setequal(g$id,wanted)||!all(g$status=="UPDATED")||any(g$bootstrap)||any(g$query_days>14L))stop("Incomplete per-gauge benchmark evidence.")
 }
 invisible(x)
}
prepare_streamflow_expansion <- function() {
 expansion_benchmarks();root<-expansion_root();dir.create(root,recursive=TRUE,showWarnings=FALSE)
 sites<-expansion_sites();input<-file.path(small_flow_root(),"expanded/viewer")
 source("R/streamflow-daily.R",local=TRUE);p<-streamflow_snapshot_check(input,sites$id)
 e<-read.csv(file.path(input,"eligibility.csv"),stringsAsFactors=FALSE)
 if(!all(e$status[e$id%in%expansion_review()$id]=="ELIGIBLE"))stop("New candidates no longer satisfy source eligibility.")
 for(i in seq_along(p$gauges)){j<-match(p$gauges[[i]]$id,sites$id);p$gauges[[i]]$management_note<-sites$management_note[j]}
 snapshot<-file.path(root,"snapshot");streamflow_copy_snapshot(input,snapshot)
 jsonlite::write_json(p,file.path(snapshot,"streamflow-data.json"),auto_unbox=TRUE,na="null",digits=10)
 e$management_note<-sites$management_note[match(e$id,sites$id)];write.csv(e,file.path(snapshot,"eligibility.csv"),row.names=FALSE,na="")
 review<-expansion_review();source("R/streamflow-flood-context.R",local=TRUE)
 original<-Filter(function(g)g$id%in%streamflow_network_sites()$id,p$gauges)
 for(i in seq_len(nrow(review))){g<-Filter(function(g)g$id==review$id[i],p$gauges)[[1]]
  distances<-vapply(original,function(b)flood_context_distance(g$lat,g$lon,b$lat,b$lon),numeric(1));k<-which.min(distances)
  review$nearest_existing_gauge[i]<-original[[k]]$name;review$nearest_existing_km[i]<-round(distances[k],1)
  review$drainage_sqmi[i]<-g$drainage_sqmi
 }
 write.csv(review,file.path(snapshot,"gauge-review.csv"),row.names=FALSE)
 for(f in c("benchmark-pairs.csv","benchmark-plan.csv",unlist(lapply(1:3,function(i)paste0("trial-",i,"-",c("baseline","expanded"),"-gauges.csv"))))) small_flow_copy(file.path(small_flow_root(),f),file.path(root,"evidence",f))
 print(data.frame(status="READY",gauges=length(p$gauges),additions=10L,cutoff=p$cutoff,bytes=sum(file.info(list.files(snapshot,recursive=TRUE,full.names=TRUE))$size)),row.names=FALSE)
 invisible(snapshot)
}
expansion_safe <- function(path) {
 is.character(path)&&length(path)==1L&&!is.na(path)&&grepl("^[A-Za-z0-9_./-]+$",path)&&!startsWith(path,"/")&&
 !any(strsplit(path,"/",fixed=TRUE)[[1]]%in%c(".","..",""))&&
 (grepl("^data/raw/streamflow-small-watershed-pilot/(usgs|statistics)/[a-f0-9]{64}[.]json([.]rds)?$",path)||
 grepl("^data/raw/streamflow-small-watershed-pilot/nwps/(USGS-[0-9]{8}|regional-inventory)[.]json([.]rds)?$",path)||
 grepl("^data/diagnostics/streamflow-small-watershed-pilot/expanded/state/USGS-[0-9]{8}[.]rds([.]sha256)?$",path)||
 grepl("^data/diagnostics/streamflow-expansion/(snapshot|evidence)/[A-Za-z0-9_/-]+[.](csv|json|js|css|html|png|txt)$",path)||
 grepl("^data/diagnostics/streamflow-expansion/snapshot/(leaflet-package-LICENSE|images/[A-Za-z0-9_.-]+)$",path))
}
expansion_verifier <- function() {
 e<-new.env(parent=globalenv());sys.source("R/streamflow-transfer.R",envir=e);e$streamflow_transfer_safe<-expansion_safe;e
}
export_streamflow_expansion <- function() {
 prepare_streamflow_expansion();roots<-c("data/raw/streamflow-small-watershed-pilot","data/diagnostics/streamflow-small-watershed-pilot/expanded/state",file.path(expansion_root(),c("snapshot","evidence")))
 paths<-sort(unique(unlist(lapply(roots,list.files,recursive=TRUE,full.names=TRUE),use.names=FALSE)))
 if(!length(paths)||!all(vapply(paths,expansion_safe,logical(1))))stop("Unexpected file in expansion seed; review before transfer.")
 links<-Sys.readlink(paths);if(any(!is.na(links)&nzchar(links)))stop("Links are not transfer inputs.")
 work<-tempfile("expansion-export-");dir.create(work);on.exit(unlink(work,recursive=TRUE),add=TRUE)
 for(f in paths)small_flow_copy(f,file.path(work,f))
 files<-lapply(paths,function(f)list(path=f,bytes=unname(file.info(f)$size),sha256=expansion_hash(f)))
 jsonlite::write_json(list(schema_version=1L,files=files),file.path(work,"streamflow-transfer.json"),auto_unbox=TRUE,pretty=TRUE)
 out<-file.path(expansion_root(),"transfer");dir.create(out,showWarnings=FALSE);bundle<-file.path(normalizePath(out,winslash="/"),"swc-streamflow-expansion.tar.gz")
 verifier<-expansion_verifier();tar<-verifier$streamflow_transfer_tar()
 old<-setwd(work);on.exit(setwd(old),add=TRUE);utils::tar(bundle,c("streamflow-transfer.json",paths),compression="gzip",tar=tar,extra_flags="--format=ustar");setwd(old)
 writeLines(paste(expansion_hash(bundle),basename(bundle)),paste0(bundle,".sha256"))
 v<-verifier$verify_streamflow_transfer(bundle)
 print(data.frame(status="VERIFIED",files=nrow(v),bytes=sum(v$bytes),bundle_bytes=file.info(bundle)$size));message(bundle);invisible(bundle)
}
import_streamflow_expansion <- function(bundle) {
 source("R/streamflow-staging.R",local=TRUE);streamflow_staging_guard()
 v<-expansion_verifier()$verify_streamflow_transfer(bundle);work<-attr(v,"extract_dir");on.exit(unlink(work,recursive=TRUE),add=TRUE)
 backup<-file.path(expansion_root(),"import-backups",format(Sys.time(),"%Y%m%dT%H%M%S"));copied<-0L
 for(f in v$path){src<-file.path(work,f)
  if(file.exists(f)&&expansion_hash(f)==expansion_hash(src))next
  if(file.exists(f))small_flow_copy(f,file.path(backup,f))
  small_flow_copy(src,f);copied<-copied+1L
 }
 print(data.frame(status="PASS",files=nrow(v),copied=copied,production_changed=FALSE));invisible(v)
}
expansion_context <- function(network,accepted=NULL) {
 source("R/streamflow-flood-context.R",local=TRUE)
 p<-jsonlite::read_json(file.path(network,"streamflow-data.json"));old<-if(!is.null(accepted)&&file.exists(accepted))jsonlite::read_json(accepted)$gauges else list()
 metrics<-new.env(parent=emptyenv());metrics$requests<-0L;metrics$bytes<-0;metrics$rows<-list();metrics$deadline<-Sys.time()+30
 rows<-lapply(p$gauges,function(g){
  prior<-Filter(function(x)identical(x$id,g$id),old)
  if(length(prior)==1L)r<-prior[[1]] else {
   # Public seed references only; no embedded NOAA observation is promoted as current.
   response<-tryCatch(flood_context_request(g$id,download=FALSE,metrics=metrics,cache=small_flow_paths()$noaa),error=function(e)list(data=NULL,status=0L,fetched_utc="",stale=TRUE,note=conditionMessage(e)))
   r<-flood_context_parse(g,response)
  }
  r$observed_usable<-FALSE;r$stale_inventory<-TRUE;r
 })
 lids<-vapply(rows,`[[`,character(1),"lid");if(anyDuplicated(lids[nzchar(lids)]))stop("NOAA crosswalk is ambiguous.")
 root<-file.path(expansion_root(),"context");dir.create(root,showWarnings=FALSE)
 x<-list(schema_version=1L,pilot="swc-flood-context",built_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),daily_flow_start=p$start,daily_flow_cutoff=p$cutoff,reference_cache_days=7L,observation_freshness_hours=24L,gauges=rows)
 jsonlite::write_json(x,file.path(root,"flood-context.json"),auto_unbox=TRUE,na="null",null="null",digits=10)
 write.csv(do.call(rbind,lapply(rows,function(r)data.frame(id=r$id,name=r$name,match=r$match,thresholds=r$threshold_count,impacts=r$impact_count,note=r$note))),file.path(root,"availability.csv"),row.names=FALSE)
 write.csv(data.frame(mode="cached_reference_review",gauges=length(rows),requests=0L),file.path(root,"benchmark-history.csv"),row.names=FALSE)
 root
}
build_expansion_widget <- function(accepted=NULL) {
 source("R/streamflow-flood-context.R",local=TRUE)
 input<-file.path(expansion_root(),"snapshot");sites<-expansion_sites()
 source("R/streamflow-daily.R",local=TRUE);streamflow_snapshot_check(input,sites$id)
 widget<-file.path(expansion_root(),"viewer/streamflow");context<-expansion_context(input,accepted)
 build_flood_context_viewer(input,context,widget,expected_ids=sites$id)
 p<-file.path(widget,"index.html");html<-expansion_read(p)
 html<-sub('</header>','<p class="muted">42-gauge staging review: 32 existing gauges plus 10 reviewed tributaries. NOAA content is cached reference information; current NOAA observations are withheld. No daily roster has changed. <a href="gauge-review.csv">Download geographic and management review</a>.</p></header>',html,fixed=TRUE)
 writeBin(charToRaw(html),p)
 # The trial owns its final seals after adding review notes and versioned assets.
 file.remove(file.path(widget,"flood-release.json"))
 source("R/site-cache.R",local=TRUE);swc_cache_version_app(widget)
 validate_flood_context_viewer(widget,check_seal=FALSE,expected_ids=sites$id)
 invisible(widget)
}
expansion_stage_html <- function(html,base,trial) {
 # Accepted data paths stay on the standard staging prefix; all connected UI,
 # wildfire and flow references resolve to this isolated copy of the connected tree.
 if(grepl('<base href="',html,fixed=TRUE))html<-sub('<base href="[^"]*">',paste0('<base href="',base,'">'),html)
 html<-gsub('(/climate/watch(-staging)?/daily-explorer/|(\\.\\./)+)?connected/',trial,html,perl=TRUE)
 html
}
expansion_flow_context <- function(root,widget) {
 p<-jsonlite::read_json(file.path(widget,"streamflow-data.json"));by_date<-list()
 for(g in p$gauges)for(r in jsonlite::read_json(file.path(widget,g$hydrograph))$rows){
  values<-c(r$cfs,r$p10,r$p90)
  if(!isTRUE(r$history_supported)||length(values)!=3L||any(!is.finite(values)))next
  by_date[[r$date]]<-c(by_date[[r$date]],list(list(state=g$state,low=r$cfs<r$p10,high=r$cfs>r$p90)))
 }
 path<-file.path(root,"context-catalog.json");catalog<-jsonlite::read_json(path)
 for(f in unique(unlist(catalog$months,use.names=FALSE))){
  if(!grepl('^context/[0-9]{4}-[0-9]{2}[.]json$',f))stop("Unexpected activity-context route.")
  file<-file.path(root,f);x<-jsonlite::read_json(file)
  for(i in seq_along(x$days)){date<-x$days[[i]]$date
   for(region in c("AZNM","AZ","NM")){
    gauges<-Filter(function(g)region=="AZNM"||g$state==region,by_date[[date]])
    x$days[[i]]$flow[[region]]<-list(available=date>=p$start&&date<=p$cutoff,eligible=length(gauges),
     low=sum(vapply(gauges,`[[`,logical(1),"low")),high=sum(vapply(gauges,`[[`,logical(1),"high")))
   }
  }
  jsonlite::write_json(x,file,auto_unbox=TRUE,na="null",null="null",digits=10)
 }
 catalog$flow_start<-p$start;catalog$flow_end<-p$cutoff
 jsonlite::write_json(catalog,path,auto_unbox=TRUE,null="null",digits=10)
 invisible(TRUE)
}
build_streamflow_expansion_trial <- function(source_dir="site/_site/daily-explorer") {
 source("R/streamflow-staging.R",local=TRUE);streamflow_staging_guard()
 source("scripts/load-daily-explorer-connected.R",local=FALSE);source("R/daily-explorer-connected-staging.R",local=FALSE)
 validate_connected_static(source_dir)
 original<-file.path(source_dir,"connected");output<-file.path(expansion_root(),"viewer")
 seal<-expansion_hash(file.path(original,"connected-release.json"))
 accepted<-file.path(original,"streamflow/flood-context.json")
 files<-list.files(original,recursive=TRUE)
 # Old seals do not describe this adapted tree. Only the new trial seal is authoritative.
 files<-files[!startsWith(files,"streamflow/")&!basename(files)%in%c("connected-release.json","cache-assets.json","streamflow-release.json","streamflow-expansion-release.json")]
 for(f in files)small_flow_copy(file.path(original,f),file.path(output,f))
 widget<-build_expansion_widget(accepted)
 expansion_flow_context(output,widget)
 catalog<-jsonlite::read_json(file.path(original,"connected-catalog.json"))
 pages<-unique(c("index.html","current/index.html",vapply(catalog$months,`[[`,character(1),"viewer")))
 base<-"/climate/watch-staging/daily-explorer/";trial<-paste0(base,"streamflow-expansion-trial/")
 for(f in pages){html<-expansion_read(file.path(original,f));assetbase<-base
  if(startsWith(f,"months/")){month<-strsplit(f,"/",fixed=TRUE)[[1]][2];row<-Filter(function(m)m$month==month,catalog$months);stopifnot(length(row)==1L);assetbase<-paste0(base,"archive/wy",row[[1]]$water_year,"/months/",month,"/")}
  html<-expansion_stage_html(html,assetbase,trial)
  writeBin(charToRaw(html),file.path(output,f))
 }
 all<-setdiff(list.files(output,recursive=TRUE),"streamflow-expansion-release.json")
 manifest<-list(schema_version=1L,staging_only=TRUE,gauges=42L,ids=expansion_sites()$id,source_seal=seal,
  files=lapply(all,function(f)list(path=f,sha256=expansion_hash(file.path(output,f)))))
 jsonlite::write_json(manifest,file.path(output,"streamflow-expansion-release.json"),auto_unbox=TRUE,pretty=TRUE)
 validate_streamflow_expansion_trial(source_dir=source_dir)
}
validate_streamflow_expansion_trial <- function(source_dir="site/_site/daily-explorer") {
 root<-file.path(expansion_root(),"viewer");m<-jsonlite::read_json(file.path(root,"streamflow-expansion-release.json"));sites<-expansion_sites()
 stopifnot(isTRUE(m$staging_only),m$gauges==42L,setequal(unlist(m$ids),sites$id))
 for(f in m$files){if(!grepl("^[A-Za-z0-9_./-]+$",f$path)||startsWith(f$path,"/")||any(strsplit(f$path,"/",fixed=TRUE)[[1]]%in%c(".","..","")))stop("Unsafe trial file.")
  if(!identical(f$sha256,expansion_hash(file.path(root,f$path))))stop("Modified trial file: ",f$path)
 }
 if(m$source_seal!=expansion_hash(file.path(source_dir,"connected/connected-release.json")))stop("Accepted Explorer changed during trial preparation.")
 source("R/streamflow-flood-context.R",local=TRUE);validate_flood_context_viewer(file.path(root,"streamflow"),check_seal=FALSE,expected_ids=sites$id)
 cat<-jsonlite::read_json(file.path(root,"connected-catalog.json"));stopifnot(identical(cat,jsonlite::read_json(file.path(source_dir,"connected/connected-catalog.json"))))
 years<-sort(unique(vapply(Filter(function(m)m$kind=="archive",cat$months),`[[`,numeric(1),"water_year")));stopifnot(identical(as.integer(years),c(2025L,2026L)))
 for(f in unique(c("index.html","current/index.html",vapply(cat$months,`[[`,character(1),"viewer")))){
  html<-expansion_read(file.path(root,f));if(!grepl("streamflow-expansion-trial/",html,fixed=TRUE)||grepl('src="[^\"]*(\\.\\./)+connected/',html))stop("Unadapted trial route: ",f)
  if(f!="index.html"&&!grepl('id="streamflow-panel"',html,fixed=TRUE))stop("Missing combined Streamflow section.")
 }
 print(data.frame(status="PASS",gauges=42L,archive_years=length(years),pages=length(cat$months)+1L,requests=0L),row.names=FALSE);invisible(m)
}
