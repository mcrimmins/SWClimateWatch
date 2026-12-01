# Isolated candidate assessment; operational roster and processed state remain read-only.
source("scripts/load-streamflow-network.R")
small_flow_root <- function() "data/diagnostics/streamflow-small-watershed-pilot"
small_flow_candidates <- function(){
 data.frame(id=paste0("USGS-",c("09484000","09485000","09505200","09507980","09473000","09398000","08267500","08302500","08294195","08377900","08387000","09430600")),
 state=rep(c("AZ","NM"),each=6L),river=c("Sabino Creek near Tucson","Rincon Creek near Tucson","Wet Beaver Creek near Rimrock","East Verde River near Childs","Aravaipa Creek near Mammoth","Chevelon Creek near Winslow","Rio Hondo near Valdez","Tesuque Creek above diversions","Rio Nambe above Nambe Falls Dam","Rio Mora near Terrero","Rio Ruidoso at Hollywood","Mogollon Creek near Cliff"),
 role=c("Southern mountain watershed","Intermittent foothill watershed","Verde tributary/baseflow","Mogollon Rim tributary","Southeastern geographic gap; larger tributary","Little Colorado tributary; larger catchment","Northern mountain/snowmelt","Small Sangre de Cristo watershed","Headwater above named reservoir","Upper Pecos headwater","Southern mountain/impact context","Southwestern Gila tributary"),
 management_note="Regulation, diversions and watershed-change review pending; daily standing does not establish climate attribution",stringsAsFactors=FALSE)
}
small_flow_paths <- function(){r<-small_flow_root();list(root=r,raw="data/raw/streamflow-small-watershed-pilot/usgs",statistics="data/raw/streamflow-small-watershed-pilot/statistics",noaa="data/raw/streamflow-small-watershed-pilot/nwps")}
small_flow_copy <- function(from,to){dir.create(dirname(to),recursive=TRUE,showWarnings=FALSE);if(!file.copy(from,to,overwrite=TRUE))stop("Cannot copy pilot asset: ",from)}
small_flow_seed <- function(){
 p<-small_flow_paths();pairs<-list(c("data/raw/streamflow-pilot",p$raw),c("data/raw/streamflow-statistics",p$statistics),c("data/raw/nwps-flood-context",p$noaa),c("data/diagnostics/streamflow-network-pilot/state",file.path(p$root,"baseline/state")))
 for(pair in pairs)if(dir.exists(pair[1]))for(f in list.files(pair[1],recursive=TRUE))if(!file.exists(file.path(pair[2],f)))small_flow_copy(file.path(pair[1],f),file.path(pair[2],f))
 invisible(p)
}
small_flow_run <- function(sites,group,cutoff,mode,download){
 p<-small_flow_paths();run_streamflow_network(cutoff,mode,download,root=file.path(p$root,group),sites=sites,cache_dir=p$raw,statistics_cache=p$statistics,stop_on_rate_limit=TRUE)
}
small_flow_coverage <- function(result){
 e<-result$eligibility;p<-jsonlite::read_json(file.path(result$viewer,"streamflow-data.json"))
 e$drainage_sqmi<-NA_real_;e$record_begin<-e$record_end<-e$series_id<-"";e$zero_days<-e$missing_or_flagged_days<-NA_integer_
 for(g in p$gauges){i<-match(g$id,e$id);area<-suppressWarnings(as.numeric(g$drainage_sqmi));if(length(area)==1L&&is.finite(area))e$drainage_sqmi[i]<-area
  for(k in c("record_begin","record_end","series_id"))e[[k]][i]<-if(is.null(g[[k]]))""else as.character(g[[k]])
  d<-jsonlite::read_json(file.path(result$viewer,g$hydrograph),simplifyVector=TRUE)$rows
  e$zero_days[i]<-sum(!is.na(d$cfs)&d$cfs==0);e$missing_or_flagged_days[i]<-sum(is.na(d$cfs))
 }
 e$benchmark_candidate<-e$status%in%c("ELIGIBLE","OBSERVATIONS_ONLY")
 write.csv(e,file.path(small_flow_root(),"eligibility.csv"),row.names=FALSE,na="");e
}
small_flow_noaa <- function(viewer,download=TRUE){
 source("R/streamflow-flood-context.R",local=TRUE);p<-jsonlite::read_json(file.path(viewer,"streamflow-data.json"));sites<-small_flow_candidates()
 metrics<-new.env(parent=emptyenv());metrics$requests<-0L;metrics$bytes<-0;metrics$rows<-list();metrics$deadline<-Sys.time()+90
 rows<-lapply(seq_len(nrow(sites)),function(i){s<-sites[i,];g<-Filter(function(g)g$id==s$id,p$gauges)
  if(length(g)!=1L)return(data.frame(id=s$id,match="NOT_ASSESSED",thresholds=0L,impacts=0L,lid="",note="USGS gauge did not build; NOAA identity/coordinates not assessed",checked_utc=""))
  tryCatch({x<-flood_context_request(s$id,download=download,refresh=FALSE,metrics=metrics,cache=small_flow_paths()$noaa);parsed<-flood_context_parse(g[[1]],x)
   data.frame(id=s$id,match=parsed$match,thresholds=parsed$threshold_count,impacts=parsed$impact_count,lid=parsed$lid,note=parsed$note,checked_utc=parsed$fetched_utc)
  },error=function(e)data.frame(id=s$id,match="UNAVAILABLE",thresholds=0L,impacts=0L,lid="",note=conditionMessage(e),checked_utc=""))
 })
 result<-do.call(rbind,rows);write.csv(result,file.path(small_flow_root(),"noaa-availability.csv"),row.names=FALSE)
 write.csv(data.frame(requests=metrics$requests,bytes=metrics$bytes),file.path(small_flow_root(),"noaa-workload.csv"),row.names=FALSE)
 invisible(result)
}
assess_small_flow <- function(cutoff=Sys.Date()-1L,download=TRUE,noaa=TRUE){
 if(download&&!nzchar(Sys.getenv("USGS_API_KEY")))stop("Set USGS_API_KEY privately in this R session before the multi-network assessment; anonymous requests cannot support this workload. Existing caches and preview remain available.")
 cutoff<-as.Date(cutoff);p<-small_flow_seed();dir.create(p$root,recursive=TRUE,showWarnings=FALSE)
 sites<-small_flow_candidates();write.csv(sites,file.path(p$root,"candidate-plan.csv"),row.names=FALSE)
 message("Bootstrap candidate observations and historical references through ",cutoff,"; source checkpoints are resumable.")
 candidate<-small_flow_run(sites,"candidates",cutoff,"bootstrap",download)
 e<-small_flow_coverage(candidate)
 message("Prepare an isolated copy of the 32-gauge control; operational state is not changed.")
 baseline<-small_flow_run(streamflow_network_sites(),"baseline",cutoff,"bootstrap",download)
 chosen<-sites[sites$id%in%e$id[e$benchmark_candidate],,drop=FALSE]
 plan<-rbind(transform(streamflow_network_sites(),group="Regional"),transform(chosen,group="Smaller watershed"))
 write.csv(plan,file.path(p$root,"benchmark-plan.csv"),row.names=FALSE)
 # Clone verified per-gauge states into the expanded arm once, leaving both controls separate.
 for(group in c("baseline","candidates"))for(f in list.files(file.path(p$root,group,"state")))if(!file.exists(file.path(p$root,"expanded/state",f)))small_flow_copy(file.path(p$root,group,"state",f),file.path(p$root,"expanded/state",f))
 if(noaa)small_flow_noaa(candidate$viewer,download)
 write.csv(data.frame(cutoff=as.character(cutoff),configured=nrow(sites),eligible=sum(e$status=="ELIGIBLE"),observations_only=sum(e$status=="OBSERVATIONS_ONLY"),excluded_or_unavailable=sum(!e$benchmark_candidate),benchmark_additions=nrow(chosen)),file.path(p$root,"assessment-summary.csv"),row.names=FALSE)
 build_small_flow_viewer(candidate$viewer)
 message("Assessment complete. Review all 12 decisions before choosing additions; none were added to production.")
 invisible(e)
}
small_flow_pair <- function(a,b,trial){
 complete<-isTRUE(a$complete_source_refresh)&&isTRUE(b$complete_source_refresh)
 warm<-all(c(a$metadata_requests,b$metadata_requests,a$statistics_requests,b$statistics_requests,a$bootstrap_gauges,b$bootstrap_gauges)==0)
 data.frame(trial=trial,cutoff=a$cutoff,baseline_gauges=a$configured,expanded_gauges=b$configured,additions=b$configured-a$configured,
 baseline_requests=a$requests,expanded_requests=b$requests,baseline_seconds=a$seconds,expanded_seconds=b$seconds,added_seconds=b$seconds-a$seconds,
 baseline_bytes=a$transferred_bytes,expanded_bytes=b$transferred_bytes,complete=complete,warm=warm,
 pass=complete&&warm&&a$seconds<=60&&b$seconds<=60&&b$seconds-a$seconds<=15&&b$requests<=60)
}
benchmark_small_flow <- function(cutoff=Sys.Date()-1L,trials=3L,download=TRUE){
 if(!download)stop("Live benchmark requires downloads; use replay-small-watershed-streamflow.R for offline review.")
 if(!nzchar(Sys.getenv("USGS_API_KEY")))stop("Set USGS_API_KEY privately before paired live trials. USGS anonymous hourly limits are too low for this benchmark.")
 if(length(trials)!=1L||is.na(trials)||trials<1L||trials>3L)stop("Use 1-3 live paired trials per invocation.")
 p<-small_flow_paths();plan<-read.csv(file.path(p$root,"benchmark-plan.csv"),stringsAsFactors=FALSE)
 if(nrow(plan)<=32L)stop("No fresh candidate additions qualified; review eligibility.csv before benchmarking.")
 if(anyDuplicated(plan$id))stop("Duplicate gauges in expanded plan.")
 sites<-plan[,names(streamflow_network_sites()),drop=FALSE];pairs<-list()
 for(i in seq_len(trials)){
  message("Live pair ",i,"/",trials,": repeated completed-day revision checks, not simulated future dates.")
  arms<-if(i%%2L)c("baseline","expanded")else c("expanded","baseline")
  results<-list()
  for(arm in arms){
   results[[arm]]<-small_flow_run(if(arm=="baseline")streamflow_network_sites()else sites,arm,cutoff,"incremental_live",TRUE)
   from<-file.path(p$root,arm,"incremental_live-gauges.csv")
   small_flow_copy(from,file.path(p$root,paste0("trial-",i,"-",arm,"-gauges.csv")))
   if(any(grepl("429|rate limit",read.csv(from)$note,ignore.case=TRUE))){
    write.csv(data.frame(status="RATE_LIMITED",trial=i,arm=arm,cutoff=as.character(cutoff)),file.path(p$root,"benchmark-interruption.csv"),row.names=FALSE)
    stop("USGS rate limited this arm. Gauge diagnostics saved; remaining arms and trials deferred. Wait for quota recovery before another live run.")
   }
  }
  a<-results$baseline;b<-results$expanded
  pairs[[i]]<-small_flow_pair(a$summary,b$summary,i)
  for(g in c("baseline","expanded")){from<-file.path(p$root,g,"incremental_live-gauges.csv");small_flow_copy(from,file.path(p$root,paste0("trial-",i,"-",g,"-gauges.csv")))}
  current<-do.call(rbind,pairs);write.csv(current,file.path(p$root,"benchmark-pairs.csv"),row.names=FALSE);print(current[nrow(current),],row.names=FALSE)
  throttled<-any(grepl("429|rate limit",c(read.csv(file.path(p$root,"baseline/incremental_live-gauges.csv"))$note,read.csv(file.path(p$root,"expanded/incremental_live-gauges.csv"))$note),ignore.case=TRUE))
  if(throttled){build_small_flow_viewer(file.path(p$root,"expanded/viewer"));stop("USGS rate limited this comparison. Partial results saved and do not pass. Wait for quota recovery before another live run; no automatic request burst follows.")}
 }
 build_small_flow_viewer(file.path(p$root,"expanded/viewer"))
 print(do.call(rbind,pairs),row.names=FALSE)
 message("Live comparisons saved. Failed/partial pairs never qualify as a workload pass. Review source completeness and added runtime before selecting the final roster.")
 invisible(do.call(rbind,pairs))
}
small_flow_safe_text <- function(x){x[is.na(x)]<-"Unavailable";x<-gsub("&","&amp;",as.character(x),fixed=TRUE);x<-gsub("<","&lt;",x,fixed=TRUE);x<-gsub(">","&gt;",x,fixed=TRUE);gsub('"',"&quot;",x,fixed=TRUE)}
build_small_flow_viewer <- function(source){
 root<-small_flow_root();output<-file.path(root,"viewer");dir.create(output,recursive=TRUE,showWarnings=FALSE)
 for(f in list.files(source,recursive=TRUE))small_flow_copy(file.path(source,f),file.path(output,f))
 p<-jsonlite::read_json(file.path(output,"streamflow-data.json"));p$small_watershed_pilot<-TRUE;p$candidate_ids<-small_flow_candidates()$id
 jsonlite::write_json(p,file.path(output,"streamflow-data.json"),auto_unbox=TRUE,na="null",digits=10)
 html<-paste(readLines("scripts/streamflow-assets/index.html",warn=FALSE,encoding="UTF-8"),collapse="\n")
 html<-sub('Arizona &amp; New Mexico streamflow','Smaller-watershed streamflow assessment',html,fixed=TRUE)
 html<-sub('<label>State<select',paste0('<label>Gauge group<select id="gauge-group"><option value="candidate">Smaller-watershed candidates</option><option value="regional">32-gauge regional control</option><option value="all">All built gauges</option></select></label><label>State<select'),html,fixed=TRUE)
 e<-read.csv(file.path(root,"eligibility.csv"),stringsAsFactors=FALSE)
 noaa<-file.path(root,"noaa-availability.csv");if(file.exists(noaa)){n<-read.csv(noaa,stringsAsFactors=FALSE);e$noaa_match<-n$match[match(e$id,n$id)];e$noaa_thresholds<-n$thresholds[match(e$id,n$id)];e$noaa_impacts<-n$impacts[match(e$id,n$id)];e$noaa_checked_utc<-n$checked_utc[match(e$id,n$id)]}
 candidate_built<-sum(vapply(p$gauges,function(g)g$id%in%small_flow_candidates()$id,logical(1)))
 intro<-paste0('<p class="muted">12 candidates screened; this preview contains ',candidate_built,' candidate gauges and ',length(p$gauges)-candidate_built,' regional control gauges. All exclusions remain in the coverage table. These are daily means, not instantaneous flood peaks.</p>')
 html<-sub('<p id="asof"',paste0(intro,'<p id="asof"'),html,fixed=TRUE)
 if(length(p$gauges)==candidate_built)html<-sub('<option value="regional">','<option value="regional" disabled>',html,fixed=TRUE)
 labels<-c(id="Gauge ID",river="Gauge",state="State",status="Eligibility",drainage_sqmi="Drainage area (sq mi)",supported_days="Supported calendar days",latest_day_samples="Historical samples on latest day",zero_days="Zero-flow days",missing_or_flagged_days="Missing/flagged days",noaa_match="NOAA match",noaa_thresholds="Thresholds",noaa_impacts="Impact descriptions",noaa_checked_utc="NOAA reference fetched (UTC)",reason="Reason")
 fields<-intersect(c("id","river","state","status","drainage_sqmi","supported_days","latest_day_samples","zero_days","missing_or_flagged_days","noaa_match","noaa_thresholds","noaa_impacts","noaa_checked_utc","reason"),names(e))
 table<-paste0('<details class="card"><summary>All 12 candidates: eligibility and coverage</summary><p>Includes unavailable or excluded sites. NOAA checks describe separately fetched reference availability. Daily means can obscure short flood peaks.</p><p><a href="eligibility.csv" download>Download eligibility CSV</a> | <a href="benchmark-pairs.csv" download>Download paired timings (after benchmarking)</a></p><div style="overflow:auto;max-height:480px"><table style="min-width:1900px;table-layout:auto;height:auto"><thead><tr>',paste0('<th>',small_flow_safe_text(unname(labels[fields])),'</th>',collapse=""),'</tr></thead><tbody>',paste(vapply(seq_len(nrow(e)),function(i)paste0('<tr>',paste0('<td>',small_flow_safe_text(unlist(e[i,fields],use.names=FALSE)),'</td>',collapse=""),'</tr>'),character(1)),collapse=""),'</tbody></table></div></details>')
 html<-sub('<section class="card" aria-label="Gauge map and selection">',paste0(table,'<section class="card" aria-label="Gauge map and selection">'),html,fixed=TRUE)
 writeLines(html,file.path(output,"index.html"),useBytes=TRUE)
 js<-paste(readLines("scripts/streamflow-assets/streamflow.js",warn=FALSE,encoding="UTF-8"),collapse="\n")
 hook<-"M.filtered(p.gauges,";if(!grepl(hook,js,fixed=TRUE))stop("Pilot group-filter hook changed; review client before rebuilding.")
 js<-sub(hook,"M.filtered(p.gauges.filter(g=>SmallFlowGroup.includes(g.id,p.candidate_ids,$('gauge-group').value)),",js,fixed=TRUE)
 js<-sub("for(const id of ['state','sort'])","for(const id of ['gauge-group','state','sort'])",js,fixed=TRUE)
 js<-sub("if(!embedded)$('state').value='all';","if(!embedded){$('state').value='all';$('gauge-group').value='candidate';}",js,fixed=TRUE)
 writeLines(js,file.path(output,"streamflow.js"),useBytes=TRUE)
 small_flow_copy("scripts/streamflow-small-watershed-assets/group-model.js",file.path(output,"group-model.js"))
 html<-sub('<script src="streamflow.js"', '<script src="group-model.js" defer></script><script src="streamflow.js"',html,fixed=TRUE);writeLines(html,file.path(output,"index.html"),useBytes=TRUE)
 for(f in c("eligibility.csv","benchmark-pairs.csv","assessment-summary.csv","noaa-availability.csv"))if(file.exists(file.path(root,f)))small_flow_copy(file.path(root,f),file.path(output,f))
 write.csv(data.frame(status="READY",gauges=length(p$gauges),candidates=nrow(e),cutoff=p$cutoff,viewer_bytes=sum(file.info(list.files(output,recursive=TRUE,full.names=TRUE))$size)),file.path(root,"preview-summary.csv"),row.names=FALSE)
 invisible(output)
}
validate_small_flow <- function(){
 root<-small_flow_root();sites<-small_flow_candidates();stopifnot(nrow(sites)==12L,!anyDuplicated(sites$id),!any(sites$id%in%streamflow_network_sites()$id),identical(as.integer(table(sites$state)),c(6L,6L)))
 e<-read.csv(file.path(root,"eligibility.csv"),stringsAsFactors=FALSE);stopifnot(nrow(e)==12L,setequal(e$id,sites$id))
 eligible<-e[e$status=="ELIGIBLE",,drop=FALSE]
 stopifnot(all(eligible$supported_days>=330L),all(eligible$latest_day_samples>=30L))
 p<-jsonlite::read_json(file.path(root,"viewer/streamflow-data.json"));stopifnot(isTRUE(p$small_watershed_pilot),!anyDuplicated(vapply(p$gauges,`[[`,character(1),"id")))
 expected<-as.character(seq(as.Date(p$start),as.Date(p$cutoff),by="day"));stopifnot(length(expected)==90L)
 for(g in p$gauges){d<-jsonlite::read_json(file.path(root,"viewer",g$hydrograph));stopifnot(identical(vapply(d$rows,`[[`,character(1),"date"),expected));csv<-read.csv(file.path(root,"viewer",g$csv));stopifnot(identical(csv$date,expected))}
 print(data.frame(status="PASS",candidates=nrow(e),built_gauges=length(p$gauges),eligible=sum(e$status=="ELIGIBLE"),observations_only=sum(e$status=="OBSERVATIONS_ONLY"),cutoff=p$cutoff),row.names=FALSE)
 invisible(TRUE)
}
