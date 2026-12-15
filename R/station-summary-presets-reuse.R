# Local reference and per-period reuse; operational station files stay untouched.
.reuse_source<-Filter(function(x)is.character(x)&&length(x)==1L&&grepl("station-summary-presets-reuse[.]R$",x),lapply(sys.frames(),function(f)f$ofile))
source(file.path(dirname(tail(.reuse_source,1)[[1L]]),"station-summary-presets-pilot.R"),local=TRUE)
rm(.reuse_source)

station_reuse_read <- function(path,key) {
  sidecar<-paste0(path,".sha256")
  if(!file.exists(path)||!file.exists(sidecar)||!identical(digest::digest(file=path,algo="sha256",serialize=FALSE),readLines(sidecar,warn=FALSE)))return(NULL)
  x<-tryCatch(readRDS(path),error=function(e)NULL)
  if(is.null(x)||!identical(x$key,key))NULL else x$value
}
station_reuse_write <- function(value,path,key) {
  dir.create(dirname(path),recursive=TRUE,showWarnings=FALSE)
  saveRDS(list(key=key,value=value),path)
  writeLines(digest::digest(file=path,algo="sha256",serialize=FALSE),paste0(path,".sha256"))
  invisible(value)
}
station_reuse_columns <- c("date","variable","numeric_value","observed","flag","accumulated")
station_reuse_prepare <- function(daily,snapshot,context) {
  cutoff<-as.Date(sprintf("%d-12-31",as.integer(format(as.Date(snapshot),"%Y"))-1L))
  history<-daily[daily$date<=cutoff,,drop=FALSE]
  dates<-if(nrow(history))seq(min(daily$date),cutoff,by="day")else as.Date(character())
  align<-function(v){x<-history[history$variable==v,,drop=FALSE];x[match(dates,x$date),,drop=FALSE]}
  good<-function(x,pcpn=FALSE) {
    ok<-!is.na(x$observed)&x$observed&is.finite(x$numeric_value)&
      (is.na(x$flag)|x$flag==""|(pcpn&x$flag=="T"))
    if(pcpn)ok<-ok&(is.na(x$accumulated)|!x$accumulated)&x$numeric_value>=0&x$numeric_value<=100
    else ok<-ok&abs(x$numeric_value)<=150
    ok[is.na(ok)]<-FALSE;ok
  }
  p<-align("pcpn");hi<-align("maxt");lo<-align("mint")
  valid_p<-good(p,TRUE);valid_t<-good(hi)&good(lo)&hi$numeric_value>=lo$numeric_value
  valid_t[is.na(valid_t)]<-FALSE
  prefix<-function(values,valid) {
    bad<-!valid;n<-length(valid);triples<-rep(FALSE,n)
    if(n>=3L)triples[3:n]<-bad[seq_len(n-2L)]&bad[2:(n-1L)]&bad[3:n]
    list(count=c(0,cumsum(valid)),sum=c(0,cumsum(ifelse(valid,values,0))),triples=c(0,cumsum(triples)))
  }
  calendar<-seq(as.Date("2000-01-01"),as.Date("2000-12-31"),by="day")
  baseline<-daily[daily$date>=as.Date("1991-01-01")&daily$date<=as.Date("2020-12-31"),,drop=FALSE]
  thresholds<-lapply(c("maxt","mint"),function(v)context$acis_station_temperature_thresholds(baseline,v,calendar))
  names(thresholds)<-c("maxt","mint")
  list(dates=dates,first_year=as.integer(format(min(daily$date),"%Y")),
    pcpn=prefix(p$numeric_value,valid_p),tmean=prefix((hi$numeric_value+lo$numeric_value)/2,valid_t),
    calendar=format(calendar,"%m-%d"),thresholds=thresholds)
}
station_reuse_samples <- function(prepared,variable,as_of,period) {
  empty<-data.frame(year=integer(),value=numeric(),end_date=character(),valid_days=integer(),period_days=integer())
  as_of<-as.Date(as_of);last<-as.integer(format(as_of,"%Y"))-1L
  if(!length(prepared$dates)||prepared$first_year>last)return(empty)
  years<-seq.int(prepared$first_year,last);md<-format(as_of,"%m-%d")
  ends<-as.Date(sprintf("%d-%s",years,md),format="%Y-%m-%d")
  if(md=="02-29")ends[is.na(ends)]<-as.Date(sprintf("%d-02-28",years[is.na(ends)]))
  starts<-if(period=="monsoon")as.Date(sprintf("%d-06-15",years))else
    as.Date(sprintf("%d-10-01",years-as.integer(md<"10-01")))
  days<-as.integer(ends-starts)+1L;s<-match(starts,prepared$dates);e<-match(ends,prepared$dates)
  use<-which(!is.na(s)&!is.na(e)&days>0L);if(!length(use))return(empty)
  s<-s[use];e<-e[use];days<-days[use];p<-prepared[[variable]]
  count<-p$count[e+1L]-p$count[s]
  if(variable=="pcpn")keep<-count==days else {
    gap<-rep(FALSE,length(s));long<-which(days>=3L)
    gap[long]<-(p$triples[e[long]+1L]-p$triples[s[long]+2L])>0
    keep<-count/days>=.95&!gap
  }
  if(!any(keep))return(empty)
  totals<-p$sum[e[keep]+1L]-p$sum[s[keep]]
  data.frame(year=years[use[keep]],value=if(variable=="pcpn")totals else totals/count[keep],
    end_date=as.character(ends[use[keep]]),valid_days=count[keep],period_days=days[keep])
}
station_reuse_run <- function(stations,caches,snapshot,directory,baseline=NULL,force=FALSE) {
  snapshot<-as.Date(snapshot);stopifnot(length(caches)==nrow(stations),!is.na(snapshot))
  context<-station_presets_context(TRUE)
  method<-digest::digest(list(version=1L,code=unname(tools::md5sum(c(
    "R/station-summary-presets-reuse.R","R/station-summary-presets-pilot.R",
    "R/acis-station-explorer-prototype.R","R/acis-station-current-prototype.R")))),algo="sha256")
  current<-new.env(parent=emptyenv())
  context$acis_station_reference_windows<-function(daily,variable,as_of,days=30L,period=NULL)
    station_reuse_samples(current$prepared,variable,as_of,period)
  context$acis_station_temperature_thresholds<-function(daily,variable,dates,...)
    current$prepared$thresholds[[variable]][match(format(as.Date(dates),"%m-%d"),current$prepared$calendar)]
  context$acis_station_freeze_season<-function(...)list(count=NA_integer_,normal=NA_real_,anomaly=NA_real_,normal_years=0L,start=NA_character_,end=NA_character_)
  rows<-list();hits<-built<-0L;summary_hits<-summary_built<-c(monsoon=0L,water_year=0L)
  started<-proc.time()[["elapsed"]]
  for(i in seq_len(nrow(stations))) {
    cache<-caches[[i]];daily<-cache$daily;uid<-as.integer(stations$uid[i])
    hist_end<-as.Date(sprintf("%d-12-31",as.integer(format(snapshot,"%Y"))-1L))
    relevant<-daily$date<=hist_end|(daily$date>=as.Date("1991-01-01")&daily$date<=as.Date("2020-12-31"))
    reference_input<-daily[relevant,station_reuse_columns,drop=FALSE];rownames(reference_input)<-NULL
    refkey<-digest::digest(list(method,uid,hist_end,reference_input),algo="sha256")
    refpath<-file.path(directory,"references",paste0(refkey,".rds"))
    prepared<-if(force)NULL else station_reuse_read(refpath,refkey)
    if(is.null(prepared)){prepared<-station_reuse_prepare(daily,snapshot,context=station_presets_context());station_reuse_write(prepared,refpath,refkey);built<-built+1L}else hits<-hits+1L
    current$prepared<-prepared
    for(period in c("monsoon","water_year")) {
      w<-station_preset_window(snapshot,period)
      observed<-daily[daily$date>=w$start&daily$date<=w$end,,drop=FALSE]
      observation_input<-observed[,station_reuse_columns,drop=FALSE];rownames(observation_input)<-NULL
      key<-digest::digest(list(refkey,period,w$start,w$end,cache$as_of>=w$end,observation_input),algo="sha256")
      path<-file.path(directory,"summaries",paste0(key,".rds"))
      row<-if(force)NULL else station_reuse_read(path,key)
      if(is.null(row)) {
        thin<-cache;thin$daily<-observed
        row<-withr::with_envvar(c(SWC_TIMING_ENABLED="false"),context$acis_station_explorer_rows(stations[i,,drop=FALSE],w$end,caches=list(thin),periods=period))
        station_reuse_write(row,path,key);summary_built[period]<-summary_built[period]+1L
      }else summary_hits[period]<-summary_hits[period]+1L
      row$as_of<-as.character(snapshot);row$cache_as_of<-as.character(cache$as_of);row$period_end<-as.character(w$end)
      if(!is.null(baseline))for(field in grep("^freeze_",names(baseline),value=TRUE))row[[field]]<-baseline[[field]][match(uid,baseline$uid)]
      rows[[length(rows)+1L]]<-row
    }
    if(i%%10L==0L||i==nrow(stations))message("Preset reuse: ",i,"/",nrow(stations)," stations; ",hits," reference hits, ",built," built.")
  }
  list(rows=do.call(rbind,rows),summary=data.frame(stations=nrow(stations),snapshot=as.character(snapshot),reference_hits=hits,reference_built=built,
    monsoon_hits=summary_hits[["monsoon"]],monsoon_built=summary_built[["monsoon"]],
    water_year_hits=summary_hits[["water_year"]],water_year_built=summary_built[["water_year"]],requests=0L,
    seconds=proc.time()[["elapsed"]]-started))
}
