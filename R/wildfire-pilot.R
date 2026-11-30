# Isolated NIFC assessment/viewer. No operational site or daily-workflow writes.
wildfire_sources <- function() {
  base <- "https://services3.arcgis.com/T4QMspbfLg3qTGWY/arcgis/rest/services/"
  setNames(paste0(base,c("WFIGS_Incident_Locations_Current","WFIGS_Incident_Locations",
    "WFIGS_Interagency_Perimeters","WFIGS_Daily_Perimeters_Public","WFIGS_Interagency_Perimeters_Current"),"/FeatureServer/0"),
    c("current","incidents","perimeters","daily","perimeters_current"))
}
wildfire_cases <- function() data.frame(id=c("current","fire-season-2025","quiet-2025"),
  label=c("Current source snapshot","May-August 2025","January 2025"),
  start=c(NA,"2025-05-01","2025-01-01"),end_exclusive=c(NA,"2025-09-01","2025-02-01"))
wildfire_root <- function() "data/diagnostics/wildfire-pilot"
wildfire_utc <- function(x=Sys.time()) format(x,"%Y-%m-%dT%H:%M:%SZ",tz="UTC")
wildfire_id <- function(x) {
  if(is.null(x)||length(x)!=1L||is.na(x))return(NULL)
  x<-tolower(gsub("[{}]","",x))
  if(!grepl("^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$",x))return(NULL)
  x
}
wildfire_number <- function(x,minimum=0,maximum=Inf) {
  if(is.null(x)||length(x)!=1L)return(NULL)
  v<-suppressWarnings(as.numeric(x));if(is.na(v)||!is.finite(v)||v<minimum||v>maximum)NULL else v
}
wildfire_text <- function(x) {
  if(is.null(x)||length(x)!=1L||is.na(x)||!nzchar(trimws(as.character(x))))NULL else trimws(as.character(x))
}
wildfire_time <- function(x) {
  v<-wildfire_number(x,minimum=1);if(is.null(v))return(NULL)
  wildfire_utc(as.POSIXct(v/1000,origin="1970-01-01",tz="UTC"))
}
wildfire_context <- function(download=TRUE,refresh=FALSE) {
  e<-new.env(parent=emptyenv());e$download<-download;e$refresh<-refresh;e$rows<-list();e$requests<-0L;e
}
wildfire_get <- function(url,params=list(),ctx) {
  req<-do.call(httr2::req_url_query,c(list(httr2::request(url)),c(list(f="json"),params)))
  key<-digest::digest(req$url,algo="sha256",serialize=FALSE)
  ctx$seen<-union(ctx$seen,key)
  dir<-"data/raw/wildfire-pilot";dir.create(dir,recursive=TRUE,showWarnings=FALSE)
  path<-file.path(dir,paste0(key,".json"));marker<-paste0(path,".rds")
  meta<-if(file.exists(marker))tryCatch(readRDS(marker),error=function(e)NULL)else NULL
  valid<-file.exists(path)&&is.list(meta)&&identical(meta$url,req$url)&&
    identical(meta$sha256,digest::digest(file=path,algo="sha256",serialize=FALSE))
  start<-Sys.time();reuse<-valid&&!ctx$refresh
  if(is.function(ctx$policy))reuse<-ctx$policy(key,valid,meta)
  limit<-if(is.null(ctx$max_requests))60L else ctx$max_requests
  if(!reuse&&ctx$download&&ctx$requests>=limit){ctx$pending<-union(ctx$pending,key);if(valid)reuse<-TRUE else stop("Wildfire request budget reached; missing input queued for retry.")}
  if(!reuse){
    if(!ctx$download)stop("Verified wildfire cache missing; enable options(swc.wildfire.download=TRUE).")
    if(ctx$requests>=limit)stop("Wildfire request safety limit reached; cached pages retained for resume.")
    ctx$requests<-ctx$requests+1L
    req<-httr2::req_timeout(httr2::req_user_agent(req,"SWClimateWatch-local-wildfire-pilot"),if(is.null(ctx$timeout))60 else ctx$timeout)
    response<-tryCatch(httr2::req_perform(req),error=function(e){ctx$pending<-union(ctx$pending,key);stop(e)});raw<-httr2::resp_body_raw(response)
    x<-tryCatch(jsonlite::fromJSON(rawToChar(raw),simplifyVector=FALSE),error=function(e){ctx$pending<-union(ctx$pending,key);stop(e)})
    if(!is.null(x$error)){ctx$pending<-union(ctx$pending,key);stop("NIFC query failed: ",jsonlite::toJSON(x$error,auto_unbox=TRUE))}
    tmp<-tempfile(tmpdir=dir);on.exit(unlink(tmp),add=TRUE);writeBin(raw,tmp)
    if(!file.copy(tmp,path,overwrite=TRUE))stop("Cannot retain wildfire source cache.")
    meta<-list(url=req$url,sha256=digest::digest(file=path,algo="sha256",serialize=FALSE),fetched_utc=wildfire_utc())
    saveRDS(meta,marker);ctx$pending<-setdiff(ctx$pending,key)
  }else x<-jsonlite::read_json(path)
  if(!is.null(x$error))stop("Cached NIFC error response.")
  ctx$rows[[length(ctx$rows)+1L]]<-data.frame(url=req$url,cached=reuse,bytes=file.info(path)$size,
    download_bytes=if(reuse)0 else file.info(path)$size,seconds=as.numeric(difftime(Sys.time(),start,units="secs")),fetched_utc=meta$fetched_utc)
  x
}
wildfire_where <- function(case,polygon=FALSE,current=FALSE) {
  p<-if(polygon)"attr_" else ""
  where<-paste0(p,"POOState IN ('US-AZ','US-NM') AND ",p,"IncidentTypeCategory IN ('WF','RX') AND ",p,"IncidentTypeKind = 'FI'")
  if(!current)where<-paste0(where," AND ",p,"IsValid = 1 AND ",p,"IsQuarantined = 0")
  if(case$id!="current")where<-paste0(where," AND ",p,"FireDiscoveryDateTime >= DATE '",case$start,
    "' AND ",p,"FireDiscoveryDateTime < DATE '",case$end_exclusive,"'")
  where
}
wildfire_carry_where <- function(case,polygon=FALSE,current=FALSE,unknown=FALSE) {
  base<-case;base$id<-"current";p<-if(polygon)"attr_"else""
  paste0(wildfire_where(base,polygon,current)," AND ",p,"FireDiscoveryDateTime < DATE '",case$start,"' AND ",
    p,"FireOutDateTime",if(unknown)" IS NULL"else paste0(" >= DATE '",case$start,"'"))
}
wildfire_query <- function(url,where,fields,ctx,geometry=FALSE) {
  count<-wildfire_get(paste0(url,"/query"),list(where=where,returnCountOnly="true"),ctx)$count
  if(is.null(count)||count<0||count>20000)stop("Unexpected or excessive regional wildfire count.")
  result<-list()
  if(count>0)for(offset in seq(0,count-1,by=1000)) {
    x<-wildfire_get(paste0(url,"/query"),list(where=where,outFields=paste(fields,collapse=","),
      returnGeometry=tolower(as.character(geometry)),outSR=4326,orderByFields="OBJECTID ASC",
      resultOffset=offset,resultRecordCount=1000,maxAllowableOffset=if(geometry)0.0005 else 0),ctx)
    result<-c(result,x$features)
  }
  ids<-vapply(result,function(f)as.character(f$attributes$OBJECTID),character(1))
  if(length(result)!=count||anyDuplicated(ids))stop("Source changed or pagination incomplete; rerun with swc.wildfire.refresh=TRUE. Last viewer preserved.")
  result
}
wildfire_normalize <- function(features,url,current=FALSE) {
  incidents<-list();excluded<-list()
  for(f in features){
    a<-f$attributes;id<-wildfire_id(a$IrwinID);lon<-wildfire_number(f$geometry$x,-180,180);lat<-wildfire_number(f$geometry$y,-90,90)
    reason<-if(is.null(id))"missing/invalid IRWIN identity"else if(is.null(lon)||is.null(lat))"missing/invalid map location"else NULL
    if(!is.null(reason)){excluded[[length(excluded)+1L]]<-data.frame(objectid=a$OBJECTID,reason=reason);next}
    type<-wildfire_text(a$IncidentTypeCategory);state<-sub("^US-","",a$POOState)
    if(!type%in%c("WF","RX")||!state%in%c("AZ","NM"))stop("Unexpected incident type/state.")
    row<-list(id=id,objectid=a$OBJECTID,name=if(is.null(wildfire_text(a$IncidentName)))"Unnamed incident"else a$IncidentName,
      state=state,county=wildfire_text(a$POOCounty),type=type,lon=lon,lat=lat,
      discovered=wildfire_time(a$FireDiscoveryDateTime),updated=wildfire_time(a$ModifiedOnDateTime_dt),
      acres=wildfire_number(a$IncidentSize),containment=wildfire_number(a$PercentContained,0,100),
      out=wildfire_time(a$FireOutDateTime),contained=wildfire_time(a$ContainmentDateTime),
      cause=wildfire_text(a$FireCause),description=wildfire_text(a$IncidentShortDescription),
      agency=wildfire_text(a$POOProtectingAgency),complex_child=identical(a$IsCpxChild,1L)||isTRUE(a$IsCpxChild==1),
      complex=wildfire_text(a$CpxName),source_url=paste0(url,"/",a$OBJECTID,"?f=pjson"),current=current)
    incidents[[length(incidents)+1L]]<-row
  }
  if(length(incidents)) {
    # An identity can have multiple source records; keep its most recently edited record.
    ord<-order(vapply(incidents,function(x)if(is.null(x$updated))""else x$updated,character(1)),
      vapply(incidents,`[[`,numeric(1),"objectid"),decreasing=TRUE)
    incidents<-incidents[ord];incidents<-incidents[!duplicated(vapply(incidents,`[[`,character(1),"id"))]
  }
  list(incidents=incidents,excluded=if(length(excluded))do.call(rbind,excluded)else data.frame(objectid=numeric(),reason=character()))
}
wildfire_perimeters <- function(features,ids,tolerance=100) {
  # Esri JSON uses clockwise shells and counterclockwise holes. Limit ring
  # organization to hole association rather than GDAL's quadratic full analysis.
  withr::local_envvar(c(OGR_ORGANIZE_POLYGONS="ONLY_CCW"))
  by_id<-list();valid_dates<-0L;raw_vertices<-0L
  for(f in features){
    a<-f$attributes;id<-wildfire_id(a$poly_IRWINID);when<-wildfire_time(a$poly_PolygonDateTime)
    if(!is.null(when))valid_dates<-valid_dates+1L
    if(is.null(id)||!id%in%ids||is.null(f$geometry$rings))next
    old<-by_id[[id]];edited<-wildfire_time(a$poly_DateCurrent)
    key<-paste(if(is.null(when))""else when,if(is.null(edited))""else edited)
    if(!is.null(old)&&old$key>=key)next
    by_id[[id]]<-list(key=key,feature=f)
  }
  output<-list()
  for(id in names(by_id)){
    f<-by_id[[id]]$feature;a<-f$attributes
    # GDAL understands Esri ring orientation and holes; never turn every ring into a solid polygon.
    json<-jsonlite::toJSON(list(geometryType="esriGeometryPolygon",spatialReference=list(wkid=4326),features=list(f)),auto_unbox=TRUE,null="null",digits=10)
    shape<-tryCatch(sf::st_read(json,quiet=TRUE),error=function(e)stop("Cannot decode NIFC polygon ",id,": ",conditionMessage(e)))
    raw_vertices<-raw_vertices+nrow(sf::st_coordinates(shape))
    geom<-sf::st_transform(sf::st_make_valid(sf::st_geometry(shape)),5070)
    geom<-sf::st_transform(sf::st_simplify(geom,dTolerance=tolerance,preserveTopology=TRUE),4326)
    if(any(sf::st_is_empty(geom)))next
    tmp<-tempfile(fileext=".geojson")
    sf::st_write(sf::st_sf(geometry=geom),tmp,driver="GeoJSON",quiet=TRUE)
    feature<-jsonlite::read_json(tmp)$features[[1]]$geometry;unlink(tmp)
    output[[length(output)+1L]]<-list(type="Feature",geometry=feature,
      properties=list(id=id,captured=wildfire_time(a$poly_PolygonDateTime),edited=wildfire_time(a$poly_DateCurrent),
        mapped_acres=wildfire_number(a$poly_GISAcres),method=wildfire_text(a$poly_MapMethod)))
  }
  list(geo=list(type="FeatureCollection",features=output),source_records=length(features),dated_records=valid_dates,raw_vertices=raw_vertices)
}

assess_wildfire_sources <- function(ctx) {
  src<-wildfire_sources();rows<-list()
  for(name in names(src)){
    m<-wildfire_get(src[[name]],ctx=ctx)
    if(is.null(m$fields)||!identical(m$type,"Feature Layer"))stop("NIFC layer metadata unavailable: ",name)
    fields<-vapply(m$fields,`[[`,character(1),"name")
    rows[[length(rows)+1L]]<-data.frame(source=name,url=src[[name]],fields=length(fields),
      max_records=m$maxRecordCount,pagination=isTRUE(m$advancedQueryCapabilities$supportsPagination),
      temporal_versions=isTRUE(m$isDataVersioned),last_edit_utc=wildfire_time(m$editingInfo$lastEditDate),
      interpretation=if(name=="daily")"Dated perimeter records; completeness and incident histories assessed separately"else
        "Latest returned attributes; not a daily incident-status archive")
  }
  # Regional discovery-year counts establish availability, not completeness against all fires.
  coverage<-list()
  for(year in 2024:as.integer(format(Sys.Date(),"%Y"))){
    case<-data.frame(id="archive",start=paste0(year,"-01-01"),end_exclusive=paste0(year+1L,"-01-01"))
    for(name in c("incidents","perimeters")){
      x<-wildfire_get(paste0(src[[name]],"/query"),list(where=wildfire_where(case,polygon=name!="incidents"),returnCountOnly="true"),ctx)
      if(is.null(x$count))stop("Missing source count.")
      coverage[[length(coverage)+1L]]<-data.frame(year=year,source=name,records=x$count)
    }
  }
  list(inventory=do.call(rbind,rows),coverage=do.call(rbind,coverage))
}
wildfire_json <- function(x,path) jsonlite::write_json(x,path,auto_unbox=TRUE,null="null",na="null",digits=8,pretty=FALSE)
wildfire_assets <- function(root) {
  for(name in c("index.html","wildfire.css","wildfire.js","wildfire-model.js"))
    if(!file.copy(file.path("scripts/wildfire-assets",name),file.path(root,name),overwrite=TRUE))stop("Missing wildfire client asset: ",name)
  lib<-file.path(find.package("leaflet"),"htmlwidgets/lib/leaflet")
  for(name in c("leaflet.js","leaflet.css","leaflet-package-LICENSE")) {
    path<-file.path("site/stations",name);if(!file.exists(path))path<-file.path(lib,name)
    if(!file.copy(path,file.path(root,name),overwrite=TRUE))stop("Missing Leaflet asset: ",name)
  }
  dir.create(file.path(root,"images"),showWarnings=FALSE)
  file.copy(list.files(file.path(lib,"images"),full.names=TRUE),file.path(root,"images"),overwrite=TRUE)
}
build_wildfire_pilot <- function(download=TRUE,refresh=FALSE,cases=wildfire_cases(),root=wildfire_root(),context=NULL,retain_work=TRUE) {
  if(!grepl("^data/diagnostics/[A-Za-z0-9_/-]+$",root)||any(strsplit(root,"/",fixed=TRUE)[[1]]%in%c(".","..")))stop("Wildfire review output must remain under data/diagnostics.")
  stopifnot(nrow(cases)>0L,!anyDuplicated(cases$id),all(grepl("^[a-z0-9-]+$",cases$id)))
  started<-Sys.time();ctx<-if(is.null(context))wildfire_context(download,refresh)else context;src<-wildfire_sources()
  dir.create(root,recursive=TRUE,showWarnings=FALSE)
  # Build separately; source failure cannot replace the last accepted local viewer.
  work<-tempfile("build-",tmpdir=root);dir.create(work);dir.create(file.path(work,"cases"))
  assessment<-assess_wildfire_sources(ctx)
  write.csv(assessment$inventory,file.path(work,"source-inventory.csv"),row.names=FALSE,na="")
  write.csv(assessment$coverage,file.path(work,"year-coverage.csv"),row.names=FALSE)
  fields<-c("OBJECTID","IrwinID","IncidentName","IncidentTypeCategory","IncidentTypeKind","POOState","POOCounty",
    "FireDiscoveryDateTime","ModifiedOnDateTime_dt","IncidentSize","PercentContained","FireOutDateTime",
    "ContainmentDateTime","FireCause","IncidentShortDescription","POOProtectingAgency","IsCpxChild","CpxName")
  pf<-c("OBJECTID","poly_IRWINID","poly_PolygonDateTime","poly_DateCurrent","poly_GISAcres","poly_MapMethod")
  report<-list();catalog<-list();excluded<-list()
  for(i in seq_len(nrow(cases))){
    case<-cases[i,];ctx$case_id<-case$id;current<-case$id=="current";url<-src[[if(current)"current"else"incidents"]]
    t<-Sys.time();r0<-length(ctx$rows)
    message("Wildfire pilot: ",case$label,"; AZ/NM origin, wildfires and prescribed fires.")
    features<-wildfire_query(url,wildfire_where(case,current=current),fields,ctx,TRUE)
    unknown_carry<-0L
    if(!current){
      features<-c(features,wildfire_query(url,wildfire_carry_where(case),fields,ctx,TRUE))
      unknown_carry<-wildfire_get(paste0(url,"/query"),list(where=wildfire_carry_where(case,unknown=TRUE),returnCountOnly="true"),ctx)$count
      if(is.null(unknown_carry))stop("Missing unknown carry-in coverage count.")
    }
    norm<-wildfire_normalize(features,url,current);incidents<-norm$incidents
    ids<-vapply(incidents,`[[`,character(1),"id")
    purl<-src[[if(current)"perimeters_current"else"perimeters"]]
    pfeatures<-wildfire_query(purl,wildfire_where(case,TRUE,current),pf,ctx,TRUE)
    # The daily layer preserves some dated shapes, but does not promise complete daily histories.
    daily<-if(current)list()else wildfire_query(src[["daily"]],wildfire_where(case,TRUE,TRUE),pf,ctx,TRUE)
    if(!current){
      pfeatures<-c(pfeatures,wildfire_query(purl,wildfire_carry_where(case,TRUE),pf,ctx,TRUE))
      daily<-c(daily,wildfire_query(src[["daily"]],wildfire_carry_where(case,TRUE,TRUE),pf,ctx,TRUE))
    }
    mapped<-wildfire_perimeters(c(pfeatures,daily),ids)
    matched<-vapply(mapped$geo$features,function(f)f$properties$id,character(1))
    for(j in seq_along(incidents)){
      incidents[[j]]$perimeter<-incidents[[j]]$id%in%matched
      incidents[[j]]$carry_in<-!current&&!is.null(incidents[[j]]$discovered)&&substr(incidents[[j]]$discovered,1,10)<case$start
    }
    payload<-list(schema_version=1L,case=case$id,current=current,incidents=incidents,
      excluded_older_unknown_out=unknown_carry,
      source_url=url,fetched_from=min(vapply(ctx$rows[(r0+1L):length(ctx$rows)],`[[`,character(1),"fetched_utc")),
      fetched_through=max(vapply(ctx$rows[(r0+1L):length(ctx$rows)],`[[`,character(1),"fetched_utc")),
      semantics=if(current)"Current service snapshot; source updates may lag."else
        "New discoveries plus earlier fires with out dates within/after the period. Older missing-out-date records are not assumed ongoing. Details and footprints are latest archived values.")
    wildfire_json(payload,file.path(work,"cases",paste0(case$id,".json")))
    wildfire_json(mapped$geo,file.path(work,"cases",paste0(case$id,"-perimeters.json")))
    # Preserve dated-record availability without shipping every version to the browser.
    dates<-vapply(daily,function(f){x<-wildfire_time(f$attributes$poly_PolygonDateTime);if(is.null(x))NA_character_ else x},character(1))
    d_ids<-vapply(daily,function(f){x<-wildfire_id(f$attributes$poly_IRWINID);if(is.null(x))""else x},character(1))
    dated<-unique(data.frame(id=d_ids,date=dates));dated<-dated[!is.na(dated$date)&nzchar(dated$id),]
    multiple<-if(nrow(dated))sum(table(dated$id)>1L)else 0L
    if(nrow(norm$excluded)){norm$excluded$case<-case$id;excluded[[length(excluded)+1L]]<-norm$excluded}
    row<-data.frame(case=case$id,raw_incident_records=length(features),incidents=length(incidents),
      carry_in=sum(vapply(incidents,function(r)isTRUE(r$carry_in),logical(1))),excluded_older_unknown_out=unknown_carry,
      wildfire=sum(vapply(incidents,function(x)x$type=="WF",logical(1))),prescribed=sum(vapply(incidents,function(x)x$type=="RX",logical(1))),
      missing_location_or_id=nrow(norm$excluded),deduplicated=length(features)-nrow(norm$excluded)-length(incidents),
      with_perimeter=length(matched),without_perimeter=length(incidents)-length(matched),daily_records=length(daily),
      dated_daily_records=sum(!is.na(dates)),incidents_with_multiple_perimeter_times=multiple,
      downloaded_vertices=mapped$raw_vertices,seconds=as.numeric(difftime(Sys.time(),t,units="secs")))
    report[[i]]<-row
    catalog[[i]]<-list(id=case$id,label=case$label,start=case$start,end_exclusive=case$end_exclusive,
      data=paste0("cases/",case$id,".json"),geometry=paste0("cases/",case$id,"-perimeters.json"))
  }
  wildfire_assets(work)
  wildfire_json(list(pilot="swc-wildfire",schema_version=1L,built_utc=wildfire_utc(),cases=catalog,
    scope="AZ/NM point-of-origin records; not a census of every fire or fires spreading in from adjacent states.",
    source="NIFC WFIGS / IRWIN",generalization="Server display tolerance 0.0005 degrees; local polygon simplification 100 m. Not incident operations geometry."),file.path(work,"wildfire-data.json"))
  requests<-do.call(rbind,ctx$rows);write.csv(requests,file.path(work,"requests.csv"),row.names=FALSE)
  write.csv(do.call(rbind,report),file.path(work,"coverage.csv"),row.names=FALSE)
  write.csv(if(length(excluded))do.call(rbind,excluded)else data.frame(objectid=numeric(),reason=character(),case=character()),file.path(work,"excluded-records.csv"),row.names=FALSE)
  client<-list.files(work,recursive=TRUE,full.names=TRUE);viewer_bytes<-sum(file.info(client)$size)
  summary<-data.frame(mode=if(refresh)"refresh"else if(!download)"cache_replay"else"build",status="READY",cases=nrow(cases),
    requests=sum(!requests$cached),cached_requests=sum(requests$cached),download_bytes=sum(requests$download_bytes),
    viewer_bytes=viewer_bytes,seconds=as.numeric(difftime(Sys.time(),started,units="secs")),checked_utc=wildfire_utc())
  write.csv(summary,file.path(work,"build-summary.csv"),row.names=FALSE)
  wildfire_seal(work);validate_wildfire_pilot(work)
  viewer<-file.path(root,"viewer");dir.create(viewer,showWarnings=FALSE)
  for(f in list.files(work,recursive=TRUE)){
    dest<-file.path(viewer,f);dir.create(dirname(dest),recursive=TRUE,showWarnings=FALSE)
    if(!file.copy(file.path(work,f),dest,overwrite=TRUE))stop("Cannot stage local wildfire viewer.")
  }
  validate_wildfire_pilot(viewer)
  history<-file.path(root,"benchmark-history.csv")
  old<-if(file.exists(history))read.csv(history,stringsAsFactors=FALSE)else summary[FALSE,]
  write.csv(rbind(old,summary),history,row.names=FALSE)
  print(summary,row.names=FALSE)
  if(is.function(ctx$policy))message("Prepared verified wildfire cache candidate; site publication follows separately.")else message("Local wildfire pilot only. No site, staging, production or daily settings changed.")
  if(!retain_work){
    parent<-paste0(normalizePath(root,winslash="/",mustWork=TRUE),"/")
    target<-normalizePath(work,winslash="/",mustWork=TRUE)
    if(!startsWith(target,parent)||!grepl("^build-[a-f0-9]+$",basename(target)))stop("Unsafe temporary wildfire work directory.")
    unlink(target,recursive=TRUE)
  }
  invisible(list(directory=viewer,summary=summary,coverage=do.call(rbind,report)))
}
wildfire_seal <- function(root) {
  files<-setdiff(list.files(root,recursive=TRUE),"release.json")
  wildfire_json(list(pilot="swc-wildfire",files=lapply(files,function(p)list(path=p,bytes=unname(file.info(file.path(root,p))$size),
    sha256=digest::digest(file=file.path(root,p),algo="sha256",serialize=FALSE)))),file.path(root,"release.json"))
}
validate_wildfire_pilot <- function(root=file.path(wildfire_root(),"viewer")) {
  m<-jsonlite::read_json(file.path(root,"release.json"))
  for(f in m$files){
    if(!grepl("^[A-Za-z0-9_./-]+$",f$path)||any(strsplit(f$path,"/",fixed=TRUE)[[1]]%in%c("..",".")))stop("Unsafe local release path.")
    p<-file.path(root,f$path)
    if(!file.exists(p)||file.info(p)$size!=f$bytes||!identical(f$sha256,digest::digest(file=p,algo="sha256",serialize=FALSE)))stop("Changed wildfire viewer asset: ",f$path)
  }
  x<-jsonlite::read_json(file.path(root,"wildfire-data.json"));stopifnot(identical(x$pilot,"swc-wildfire"),length(x$cases)>0L,
    !anyDuplicated(vapply(x$cases,`[[`,character(1),"id")))
  total<-0L
  for(case in x$cases){
    p<-jsonlite::read_json(file.path(root,case$data));g<-jsonlite::read_json(file.path(root,case$geometry))
    ids<-vapply(p$incidents,`[[`,character(1),"id");stopifnot(!anyDuplicated(ids),p$case==case$id)
    mapped<-vapply(g$features,function(f)f$properties$id,character(1));stopifnot(!anyDuplicated(mapped),all(mapped%in%ids))
    for(r in p$incidents)stopifnot(r$state%in%c("AZ","NM"),r$type%in%c("WF","RX"),!is.null(wildfire_id(r$id)),
      is.finite(r$lat),is.finite(r$lon),identical(r$perimeter,r$id%in%mapped),
      is.null(r$containment)||(r$containment>=0&&r$containment<=100),is.null(r$acres)||r$acres>=0)
    if(!isTRUE(p$current))for(r in p$incidents)if(!is.null(r$discovered)){
      date<-substr(r$discovered,1,10)
      stopifnot(date<case$end_exclusive)
      if(date<case$start)stopifnot(isTRUE(r$carry_in),!is.null(r$out),substr(r$out,1,10)>=case$start)
      else stopifnot(!isTRUE(r$carry_in))
    }
    total<-total+length(ids)
  }
  print(data.frame(status="PASS",cases=length(x$cases),incidents=total,directory=root),row.names=FALSE)
  invisible(TRUE)
}
