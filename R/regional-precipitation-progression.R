# Local, cache-only regional precipitation curves. No operational publisher hooks.
.progress_source<-Filter(function(x)is.character(x)&&length(x)==1L&&grepl("regional-precipitation-progression[.]R$",x),lapply(sys.frames(),function(f)f$ofile))
.progress_dir<-dirname(tail(.progress_source,1)[[1L]])
for(.f in c("config.R","acis-prism.R","process-prism.R","build-prism-climatology.R","map-reference-layers.R","map-southwest.R","daily-explorer.R","acis-station-seasonal-pilot.R","conditions-synopsis-impacts-pilot.R"))
  source(file.path(.progress_dir,.f),local=TRUE)
rm(.progress_source,.progress_dir,.f)

progress_bounds <- function(season,year)acis_season_bounds(season,year)
progress_axis <- function(season) {
  b<-progress_bounds(season,2000L);dates<-seq(b[1L],b[2L],by="day")
  format(dates[format(dates,"%m-%d")!="02-29"],"%m-%d")
}
progress_weighted <- function(values,weights,min_coverage=.95) {
  if(is.null(dim(values)))values<-matrix(values,ncol=1)
  stopifnot(nrow(values)==nrow(weights),all(is.finite(weights)),all(weights>=0),all(colSums(weights)>0))
  valid<-is.finite(values)&values>=0&values<=100
  values[!valid]<-0
  area<-crossprod(weights,valid*1)
  coverage<-area/colSums(weights)
  means<-crossprod(weights,values)/area
  means[coverage<min_coverage|!is.finite(means)]<-NA_real_
  list(mean=means,coverage=coverage)
}
progress_curve <- function(daily,region,season,year,cutoff) {
  b<-progress_bounds(season,year);dates<-seq(b[1],b[2],by="day")
  rows<-daily[daily$region==region,,drop=FALSE];matched<-match(as.character(dates),rows$date)
  rain<-rows$mean[matched];coverage<-rows$coverage[matched]
  rain[dates>as.Date(cutoff)]<-NA_real_
  # cumsum deliberately stops at the first missing/unsupported day.
  cumulative<-cumsum(rain)
  data.frame(date=as.character(dates),md=format(dates,"%m-%d"),daily=rain,cumulative=cumulative,
    coverage=coverage,available=dates<=as.Date(cutoff),stringsAsFactors=FALSE)
}
progress_reference <- function(daily,region,season,years=1991:2020,min_years=24L) {
  axis<-progress_axis(season)
  samples<-vapply(years,function(year){c<-progress_curve(daily,region,season,year,sprintf("%d-12-31",year));c$cumulative[match(axis,c$md)]},numeric(length(axis)))
  count<-rowSums(is.finite(samples))
  mean<-rowMeans(samples,na.rm=TRUE)
  quantile<-function(p)apply(samples,1,function(x)if(sum(is.finite(x))>=min_years)unname(stats::quantile(x,p,na.rm=TRUE,type=8))else NA_real_)
  mean[count<min_years]<-NA_real_
  list(md=axis,mean=unname(mean),p25=quantile(.25),p75=quantile(.75),n=unname(count))
}
progress_payload <- function(daily,years,cutoff,reference_years=1991:2020) {
  views<-list()
  for(region in c("AZNM","AZ","NM"))for(season in names(acis_precipitation_seasons)) {
    ref<-progress_reference(daily,region,season,reference_years)
    curves<-lapply(years,function(year){c<-progress_curve(daily,region,season,year,cutoff)
      rows<-c[match(ref$md,c$md),,drop=FALSE]
      list(year=year,dates=as.list(rows$date),daily=as.list(rows$daily),observed=as.list(rows$cumulative),
        state=if(as.Date(cutoff)<progress_bounds(season,year)[1])"NOT_STARTED"else
          if(as.Date(cutoff)<progress_bounds(season,year)[2])"IN_PROGRESS"else"ENDED",
        supported=sum(is.finite(c$cumulative)),expected=nrow(c))})
    views[[paste(region,season,sep="-")]]<-list(reference=ref,curves=curves)
  }
  list(kind="regional-precipitation-progression-local",cutoff=as.character(cutoff),years=as.list(years),
    reference_years=as.list(reference_years),minimum_reference_years=24L,units="inches",requests=0L,
    seasons=lapply(acis_precipitation_seasons,function(s)list(label=s$label,start=s$start,end=s$end)),views=views)
}
progress_prepare_daily <- function(out,review_years=NULL,reference_years=1991:2020,cutoff=NULL) {
  manifest_path<-prism_processed_manifest_path();m<-read_prism_manifest(manifest_path)
  m<-m[m$product=="daily"&m$variable=="pcpn"&m$aoi_id==swc_prism$aoi_id&file.exists(m$path),,drop=FALSE]
  if(!nrow(m))stop("No cached daily PRISM precipitation is available.")
  latest<-max(m$end_date)
  if(is.null(cutoff))cutoff<-latest else cutoff<-as.Date(cutoff)
  if(length(cutoff)!=1L||is.na(cutoff)||cutoff>latest)stop("Requested progression cutoff is not available in cached PRISM.")
  current<-daily_explorer_water_year(cutoff)
  if(is.null(review_years))review_years<-seq.int(current-2L,current)
  review_years<-sort(unique(as.integer(review_years)))
  wanted_years<-sort(unique(c(reference_years,review_years)))
  index<-daily_explorer_index(as.Date(sprintf("%d-10-01",min(wanted_years)-1L)),cutoff,m)
  index<-index[daily_explorer_water_year(index$date)%in%wanted_years,,drop=FALSE]
  if(!nrow(index))stop("No cached dates match the reference/review plan.")
  template<-terra::rast(index$path[1L])[[index$layer[1L]]]
  if(!terra::is.lonlat(template))stop("Use native geographic PRISM grids.")
  areas<-sf::st_transform(southwest_state_boundaries(c("arizona","new mexico")),terra::crs(template))
  cell_area<-terra::values(terra::cellSize(template,unit="km"),mat=FALSE)
  weights<-vapply(c("arizona","new mexico"),function(name){r<-terra::rasterize(terra::vect(areas[areas$ID==name,]),template,field=1,background=NA)
    ifelse(is.finite(terra::values(r,mat=FALSE)),cell_area,0)},numeric(terra::ncell(template)))
  colnames(weights)<-c("AZ","NM");weights<-cbind(AZNM=rowSums(weights),weights)
  cache_dir<-file.path(out,"cache");dir.create(cache_dir,recursive=TRUE,showWarnings=FALSE)
  paths<-unique(index$path);hashes<-unname(tools::md5sum(paths));names(hashes)<-paths
  if(anyNA(hashes))stop("A planned raster became unavailable.")
  algorithm<-digest::digest(list(deparse(body(progress_weighted)),weights,terra::crs(template),as.vector(terra::ext(template)),terra::res(template)),algo="sha256")
  chunks<-vector("list",length(paths));built<-reused<-0L;started<-proc.time()[["elapsed"]]
  for(i in seq_along(paths)) {
    p<-paths[i];plan<-index[index$path==p,,drop=FALSE]
    key<-digest::digest(list(algorithm,p,hashes[[p]],plan$date,plan$layer),algo="sha256")
    file<-file.path(cache_dir,paste0(key,".rds"));sidecar<-paste0(file,".sha256")
    cached<-if(file.exists(file)&&file.exists(sidecar)&&identical(digest::digest(file=file,algo="sha256",serialize=FALSE),readLines(sidecar,warn=FALSE)))tryCatch(readRDS(file),error=function(e)NULL)else NULL
    if(!is.null(cached)&&identical(cached$key,key)) {chunks[[i]]<-cached$daily;reused<-reused+1L} else {
      raster<-terra::rast(p)[[plan$layer]];terra::compareGeom(template,raster,stopOnError=TRUE)
      values<-terra::values(raster,mat=TRUE);stats<-progress_weighted(values,weights)
      rows<-do.call(rbind,lapply(seq_len(ncol(weights)),function(j)data.frame(date=plan$date,region=colnames(weights)[j],mean=unname(stats$mean[j,]),coverage=unname(stats$coverage[j,]))))
      saveRDS(list(key=key,daily=rows),file);writeLines(digest::digest(file=file,algo="sha256",serialize=FALSE),sidecar)
      chunks[[i]]<-rows;built<-built+1L
    }
    if(i==1L||i%%25L==0L||i==length(paths))message("Regional precipitation summaries: ",i,"/",length(paths)," source files; ",built," built, ",reused," reused (",round(proc.time()[["elapsed"]]-started,1),"s).")
  }
  daily<-do.call(rbind,chunks);daily<-daily[order(daily$date,daily$region),];rownames(daily)<-NULL
  if(anyDuplicated(paste(daily$date,daily$region)))stop("Duplicate regional daily rows.")
  list(daily=daily,index=index,weights=weights,cutoff=as.character(cutoff),review_years=review_years,
    reference_years=reference_years,built=built,reused=reused,
    inputs=data.frame(path=normalizePath(c(paths,manifest_path),winslash="/",mustWork=TRUE),md5=c(unname(hashes),unname(tools::md5sum(manifest_path)))))
}
progress_plot <- function(payload,region,season,year,path,operational=FALSE) {
  view<-payload$views[[paste(region,season,sep="-")]];ref<-view$reference
  curve<-Filter(function(c)c$year==year,view$curves)[[1L]]
  d<-data.frame(x=seq_along(ref$md),mean=ref$mean,p25=ref$p25,p75=ref$p75,
    observed=vapply(curve$observed,function(x)if(is.null(x))NA_real_ else x,numeric(1)))
  ticks<-which(substr(ref$md,4,5)=="01")
  labels<-format(as.Date(paste0("2000-",ref$md[ticks])),"%b")
  p<-ggplot2::ggplot(d,ggplot2::aes(x=x))+ggplot2::geom_ribbon(ggplot2::aes(ymin=p25,ymax=p75),fill="#dce7ed")+
    ggplot2::geom_line(ggplot2::aes(y=mean),colour="#6d8290",linetype=2,linewidth=.7)+
    ggplot2::geom_line(ggplot2::aes(y=observed),colour="#087f8c",linewidth=1.1,na.rm=TRUE)+
    ggplot2::scale_x_continuous(breaks=ticks,labels=labels)+ggplot2::scale_y_continuous(limits=c(0,NA),expand=ggplot2::expansion(mult=c(0,.05)))+
    ggplot2::labs(title=paste(c(AZNM="Arizona + New Mexico",AZ="Arizona",NM="New Mexico")[[region]],acis_precipitation_seasons[[season]]$label,year,sep=" | "),
      subtitle="Reference: seasons ending 1991-2020",x=NULL,y="Cumulative regional mean precipitation (inches)",
      caption=paste(c(
        "Teal: selected year. Dashed: reference mean. Shading: middle 50%.",
        paste0("Cached through ",payload$cutoff,". Area-weighted regional means; missing days stop accumulation.",
          if(curve$state=="NOT_STARTED")" Season not yet started."else if(!operational)" Local pilot."else""),
        "Data: PRISM Climate Group via RCC-ACIS | Climate Science Applications Program, University of Arizona",
        "Southwest Climate Watch | cales.arizona.edu/climate/watch/"),collapse="\n"))+
    ggplot2::theme_minimal(base_size=11)+ggplot2::theme(
      plot.title=ggplot2::element_text(face="bold",colour="#263e48"),
      plot.caption.position="plot",
      plot.margin=ggplot2::margin(t=6,r=10,b=6,l=20),
      plot.caption=ggplot2::element_text(hjust=0,size=8,colour="#526871",lineheight=1.15,margin=ggplot2::margin(t=10)))
  ragg::agg_png(path,width=1600,height=900,res=160,background="white");on.exit(grDevices::dev.off(),add=TRUE);print(p)
}
progress_html <- function(payload,operational=FALSE) {
  if(operational)payload$operational<-TRUE
  json<-gsub("<","\\u003c",as.character(jsonlite::toJSON(payload,auto_unbox=TRUE,null="null",na="null",digits=8)),fixed=TRUE)
  html<-paste0('<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Regional precipitation progression</title><style>body{font:16px/1.5 system-ui;color:#263e48;background:#f0f5f6;margin:0}main{max-width:1100px;margin:auto;padding:24px}section{background:white;border:1px solid #d5e2e6;border-radius:9px;padding:18px;margin:16px 0}select,button{padding:8px;margin-right:12px}svg{width:100%;height:auto}#detail{background:#eef5f6;padding:12px;min-height:54px}.scroll{max-height:300px;overflow:auto}table{width:100%;border-collapse:collapse;font-size:14px}td,th{padding:7px;border-bottom:1px solid #d9e4e8;text-align:left}a{color:#096a87}.note{font-size:14px;color:#526871}</style><main><p>Southwest Climate Watch &middot; Local cached-data pilot</p><h1>Regional precipitation progression</h1><p id="cutoff"></p><section><label>Region <select id="region"><option value="AZNM">Arizona + New Mexico</option><option value="AZ">Arizona</option><option value="NM">New Mexico</option></select></label><label>Season <select id="season"><option value="water">Water year (Oct-Sep)</option><option value="cool">Cool season (Oct-Mar)</option><option value="monsoon">Monsoon (Jun 15-Sep 30)</option></select></label><label>Ending year <select id="year"></select></label><p id="status"></p><p class="note">Teal: selected year &middot; dashed: reference mean &middot; shaded: middle 50% of cumulative regional histories.</p><svg id="chart" viewBox="0 0 1000 430" role="img" aria-label="Cumulative regional precipitation compared with historical reference"></svg><label>Inspect date <input id="day" type="range" min="0" aria-label="Inspect chart date"></label><div id="detail" aria-live="polite"></div><p><button id="csv">Download displayed curve CSV</button><a id="png">Latest-year PNG</a></p></section><details><summary>Daily values and reference support</summary><div class="scroll"><table><thead><tr><th>Date</th><th>Observed cumulative (in.)</th><th>Reference mean</th><th>25th-75th</th><th>Reference seasons</th></tr></thead><tbody id="table"></tbody></table></div></details><details><summary>Methods, season boundaries and missing coverage</summary><p>Regional values are cell-area-weighted daily PRISM means on fixed native-grid AZ/NM masks; combined-region weights use both states&#39; areas. At least 95% of each region&#39;s area must have valid precipitation for a daily mean. Each curve starts at its own season boundary. A missing or unsupported day stops cumulative values thereafter; future dates are never filled with zero.</p><p>Reference: 30 seasons ending in 1991-2020. Water years and cool seasons start in October of the preceding year; monsoon uses June 15-September 30. The mean and 25th/75th bands are calculated from cumulative regional histories, requiring at least 24 supported seasons at each date. These are historical ranges, not forecast intervals or sums of daily percentiles. February 29 precipitation is retained in all cumulative totals; the common display axis omits its separate point, so March 1 includes it in leap years.</p><p>Observations stop at the cached cutoff. Gray reference curves continue to season end for context. Missing/late cached seasons remain labelled. No downloads, daily workflow changes or publication. Daily-grid summaries are cached per source file and invalidated by content/geometry/algorithm changes.</p></details><p><a href="build-summary.csv">Workload</a> &middot; <a href="coverage.csv">Coverage</a> &middot; <a href="daily-regional.csv">Regional daily data</a></p><script id="payload" type="application/json">',json,'</script><script src="progression.js"></script></main></html>')
  if(operational) {
    html<-gsub('<p>Southwest Climate Watch &middot; Local cached-data pilot</p><h1>Regional precipitation progression</h1>','',html,fixed=TRUE)
    html<-gsub('No downloads, daily workflow changes or publication.','Updated from cached daily PRISM alongside the Home page.',html,fixed=TRUE)
    html<-gsub('background:#f0f5f6','background:white',html,fixed=TRUE)
    html<-gsub('padding:24px','padding:8px',html,fixed=TRUE)
    html<-gsub('<a href="build-summary.csv">Workload</a> &middot; ','',html,fixed=TRUE)
  }
  html
}
build_regional_precipitation_progression <- function(output_dir="data/diagnostics/regional-precipitation-progression",review_years=NULL) {
  started<-proc.time()[["elapsed"]];out<-impact_synopsis_output(output_dir)
  model<-progress_prepare_daily(out,review_years)
  payload<-progress_payload(model$daily,model$review_years,model$cutoff,model$reference_years)
  dir.create(file.path(out,"figures"),showWarnings=FALSE)
  for(region in c("AZNM","AZ","NM"))for(season in names(acis_precipitation_seasons))progress_plot(payload,region,season,max(model$review_years),file.path(out,"figures",paste0(region,"-",season,".png")))
  utils::write.csv(model$daily,file.path(out,"daily-regional.csv"),row.names=FALSE,na="")
  coverage<-do.call(rbind,lapply(names(payload$views),function(key){v<-payload$views[[key]];data.frame(view=key,
    minimum_reference_seasons=min(v$reference$n),endpoint_reference_seasons=tail(v$reference$n,1L),
    minimum_area_coverage=.95)}))
  utils::write.csv(coverage,file.path(out,"coverage.csv"),row.names=FALSE)
  saveRDS(model,file.path(out,"model.rds"));jsonlite::write_json(payload,file.path(out,"curves.json"),auto_unbox=TRUE,null="null",na="null",digits=8)
  writeLines(enc2utf8(progress_html(payload)),file.path(out,"index.html"),useBytes=TRUE)
  stopifnot(file.copy("scripts/regional-precipitation-progression.js",file.path(out,"progression.js"),overwrite=TRUE))
  code<-c("R/regional-precipitation-progression.R","R/daily-explorer.R","R/acis-station-seasonal-pilot.R","scripts/regional-precipitation-progression.js")
  inputs<-rbind(model$inputs,data.frame(path=normalizePath(code,winslash="/",mustWork=TRUE),md5=unname(tools::md5sum(code))))
  utils::write.csv(inputs,file.path(out,"input-checksums.csv"),row.names=FALSE)
  files<-c("daily-regional.csv","coverage.csv","model.rds","curves.json","index.html","progression.js","input-checksums.csv",paste0("figures/",as.vector(outer(c("AZNM","AZ","NM"),names(acis_precipitation_seasons),paste,sep="-")),".png"))
  summary<-data.frame(status=if(all(coverage$minimum_reference_seasons>=24L))"READY"else"PARTIAL",cutoff=model$cutoff,regions=3L,seasons=3L,reference_years=30L,requests=0L,
    source_files=nrow(model$inputs)-1L,files_built=model$built,files_reused=model$reused,input_bytes=sum(file.info(inputs$path)$size),
    output_bytes=sum(file.info(file.path(out,files))$size),seconds=proc.time()[["elapsed"]]-started)
  utils::write.csv(summary,file.path(out,"build-summary.csv"),row.names=FALSE)
  files<-c(files,"build-summary.csv");utils::write.csv(data.frame(path=files,sha256=vapply(file.path(out,files),function(p)digest::digest(file=p,algo="sha256",serialize=FALSE),character(1))),file.path(out,"release-checksums.csv"),row.names=FALSE)
  print(summary,row.names=FALSE);invisible(list(directory=out,summary=summary))
}
validate_regional_precipitation_progression <- function(directory="data/diagnostics/regional-precipitation-progression") {
  h<-utils::read.csv(file.path(directory,"input-checksums.csv"),stringsAsFactors=FALSE)
  if(any(!file.exists(h$path))||!identical(unname(tools::md5sum(h$path)),h$md5))stop("Cached inputs changed; rebuild the progression pilot.")
  h<-utils::read.csv(file.path(directory,"release-checksums.csv"),stringsAsFactors=FALSE)
  for(i in seq_len(nrow(h)))if(!file.exists(file.path(directory,h$path[i]))||digest::digest(file=file.path(directory,h$path[i]),algo="sha256",serialize=FALSE)!=h$sha256[i])stop("Progression output missing or changed: ",h$path[i])
  model<-readRDS(file.path(directory,"model.rds"));replay<-progress_payload(model$daily,model$review_years,model$cutoff,model$reference_years)
  expected<-jsonlite::toJSON(replay,auto_unbox=TRUE,null="null",na="null",digits=8)
  actual<-impact_synopsis_read(file.path(directory,"curves.json"))
  stopifnot(identical(as.character(expected),as.character(jsonlite::toJSON(actual,auto_unbox=TRUE,null="null",na="null",digits=8))))
  samples<-unique(c(1L,which(model$index$date=="2000-02-29")[1L],nrow(model$index)));samples<-samples[!is.na(samples)]
  for(i in samples) {
    row<-model$index[i,];values<-terra::values(terra::rast(row$path)[[row$layer]],mat=FALSE)
    for(region in colnames(model$weights)) {
      w<-model$weights[,region];valid<-is.finite(values)&values>=0&values<=100&w>0
      mean<-if(sum(w[valid])/sum(w)>=.95)stats::weighted.mean(values[valid],w[valid])else NA_real_
      got<-model$daily$mean[model$daily$date==row$date&model$daily$region==region]
      stopifnot(length(got)==1L,isTRUE(all.equal(mean,got,tolerance=1e-10,check.attributes=FALSE)))
    }
  }
  print(data.frame(status="PASS",regions=3L,seasons=3L,requests=0L,independent_grid_checks=length(samples)*3L),row.names=FALSE)
  invisible(TRUE)
}
