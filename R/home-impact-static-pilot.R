# Standalone PNG figures built only from the accepted local impact-map release.
.static_source<-Filter(function(x)is.character(x)&&length(x)==1L&&grepl("home-impact-static-pilot[.]R$",x),lapply(sys.frames(),function(f)f$ofile))
source(file.path(dirname(tail(.static_source,1)[[1L]]),"home-impact-maps-pilot.R"),local=TRUE)
rm(.static_source)

home_static_color <- function(type) {
  if(grepl("TORNADO",type))"#b32b3c"else if(grepl("FLASH FLOOD",type))"#c44819"else
    if(grepl("FLOOD",type))"#146fba"else if(grepl("RAIN",type))"#168c91"else
    if(grepl("HAIL",type))"#278047"else if(grepl("SNOW|ICE",type))"#7657af"else
      if(grepl("WND|WIND|DUST|DOWNBURST",type))"#93601f"else"#596b75"
}
home_static_label <- function(type) {
  labels<-c("FLASH FLOOD"="Flash flood","FLOOD"="Flood","RAIN"="Rainfall","HEAVY RAIN"="Heavy rainfall",
    "TSTM WND GST"="Thunderstorm wind gust","NON-TSTM WND GST"="Other wind gust",
    "TSTM WND DMG"="Thunderstorm wind damage","NON-TSTM WND DMG"="Other wind damage",
    "HIGH SUST WINDS"="High sustained wind","HAIL"="Hail","SNOW"="Snow","ICE STORM"="Ice storm",
    "DUST STORM"="Dust storm","DOWNBURST"="Downburst","LIGHTNING"="Lightning","TORNADO"="Tornado")
  if(type%in%names(labels))unname(labels[type])else tools::toTitleCase(tolower(gsub("_"," ",type,fixed=TRUE)))
}
home_static_points <- function(rows,fire=FALSE) {
  number<-function(x)if(is.numeric(x)&&length(x)==1L&&is.finite(x))x else NA_real_
  if(!length(rows))return(data.frame(lon=numeric(),lat=numeric(),type=character(),acres=numeric()))
  d<-do.call(rbind,lapply(rows,function(r)data.frame(lon=number(r$lon),lat=number(r$lat),
    type=if(fire)"Wildfire"else r$type,acres=number(r$acres))))
  d[is.finite(d$lon)&abs(d$lon)<=180&is.finite(d$lat)&abs(d$lat)<=90,,drop=FALSE]
}
home_static_case <- function(cache,date,label,partial=FALSE) {
  w<-impact_synopsis_window(date,30L)
  if(partial)cache$report_days[[substr(w$start,1,10)]]<-NULL
  x<-impact_synopsis_case(cache,date,30L,label)
  list(label=label,window=w,partial_demo=partial,
    reports=list(complete=x$reports$complete,count=x$reports$count,available_days=x$reports$available_days,
      expected_days=x$reports$expected_days,unmapped=length(x$reports$rows)-nrow(home_static_points(x$reports$rows)),rows=unname(x$reports$rows)),
    fires=list(complete=x$wildfire$complete,count=x$wildfire$new,
      unmapped=length(x$wildfire$incidents)-nrow(home_static_points(x$wildfire$incidents,TRUE)),rows=unname(x$wildfire$incidents)))
}
home_static_cases <- function(sources,dates) {
  main<-impact_synopsis_load(sources)
  qs<-sources;qs$explorer<-sources$quiet_explorer;qs$quiet_explorer<-NULL
  quiet<-impact_synopsis_load(qs)
  list(cases=list(home_static_case(main,dates[1L],"Active 30-day window"),
    home_static_case(quiet,dates[2L],"Lower-report 30-day comparison"),
    home_static_case(main,dates[1L],"Partial-coverage demonstration",TRUE)),files=unique(c(main$files,quiet$files)))
}
home_static_size <- function(acres) {
  out<-ifelse(is.na(acres),"Unavailable",ifelse(acres<10,"<10",ifelse(acres<100,"10-99",ifelse(acres<1000,"100-999",">=1,000"))))
  factor(out,levels=c("<10","10-99","100-999",">=1,000","Unavailable"))
}
home_static_table <- function(c,fire=FALSE) {
  if(!fire) {
    counts<-sort(table(vapply(c$reports$rows,`[[`,character(1),"type")),decreasing=TRUE)
    data.frame(label=c("All available reports",vapply(names(counts),home_static_label,character(1)),"Without map location"),
      value=c(if(identical(c$reports$available_days,0L))"Unavailable"else as.character(c$reports$count),as.character(as.integer(counts)),as.character(c$reports$unmapped)),
      color=c("#263e48",vapply(names(counts),home_static_color,character(1)),"#263e48"),row.names=NULL)
  } else {
    if(identical(c$fires$complete,FALSE))return(data.frame(label=c("New wildfire discoveries","Arizona / New Mexico","Largest reported size"),value="Unavailable",color="#a84216"))
    known<-Filter(function(r)!is.null(r$acres)&&is.numeric(r$acres)&&is.finite(r$acres),c$fires$rows)
    largest<-if(length(known))known[[which.max(vapply(known,`[[`,numeric(1),"acres"))]]else NULL
    d<-data.frame(label=c("New wildfire discoveries","Arizona / New Mexico","Largest reported size"),
      value=c(as.character(c$fires$count),paste(sum(vapply(c$fires$rows,function(r)r$state=="AZ",logical(1))),"/",sum(vapply(c$fires$rows,function(r)r$state=="NM",logical(1)))),
        if(is.null(largest))"Unavailable"else paste(format(largest$acres,big.mark=",",trim=TRUE),"acres")),color="#a84216")
    if(c$fires$count>length(known))d<-rbind(d,data.frame(label="Size unavailable",value=as.character(c$fires$count-length(known)),color="#a84216"))
    if(c$fires$unmapped>0L)d<-rbind(d,data.frame(label="Without map location",value=as.character(c$fires$unmapped),color="#a84216"))
    d
  }
}
home_static_map <- function(c,fire=FALSE) {
  states<-ggplot2::map_data("state",region=c("arizona","new mexico"))
  counties<-ggplot2::map_data("county",region=c("arizona","new mexico"))
  cities<-data.frame(lon=c(-112.07,-110.97,-106.65,-106.78),lat=c(33.45,32.22,35.08,32.31),
    name=c("Phoenix","Tucson","Albuquerque","Las Cruces"))
  d<-home_static_points(if(fire)c$fires$rows else c$reports$rows,fire)
  p<-ggplot2::ggplot()+ggplot2::geom_polygon(data=states,ggplot2::aes(long,lat,group=group),fill="#f1f3ef",colour="#667b83",linewidth=.6)+
    ggplot2::geom_path(data=counties,ggplot2::aes(long,lat,group=group),colour="#c4cfd0",linewidth=.15)+
    ggplot2::geom_point(data=cities,ggplot2::aes(lon,lat),shape=3,size=1,colour="#52656d")+
    ggplot2::geom_text(data=cities,ggplot2::aes(lon,lat,label=name),nudge_y=.12,size=2.6,colour="#52656d")+
    ggplot2::coord_quickmap(xlim=c(-114.9,-102.9),ylim=c(31.1,37.3),expand=FALSE)+
    ggplot2::labs(title=if(fire)"Wildfire discoveries"else"Local storm reports",x=NULL,y=NULL)+
    ggplot2::theme_void(base_size=12)+ggplot2::theme(plot.title=ggplot2::element_text(face="bold",colour="#263e48",size=15),
      legend.position="bottom",legend.title=ggplot2::element_text(size=9),legend.text=ggplot2::element_text(size=9),plot.margin=ggplot2::margin(8,12,4,12))
  if(nrow(d)&&!fire) p<-p+ggplot2::geom_point(data=d,ggplot2::aes(lon,lat,colour=type),size=2.6,alpha=.75)+
    ggplot2::scale_colour_manual(values=setNames(vapply(unique(d$type),home_static_color,character(1)),unique(d$type)),guide="none")
  if(nrow(d)&&fire) {
    d$size<-home_static_size(d$acres)
    p<-p+ggplot2::geom_point(data=d,ggplot2::aes(lon,lat,size=size,fill=size),shape=21,colour="#a84216",stroke=.7,alpha=.8)+
      ggplot2::scale_size_manual(name="Latest reported acres",values=c("<10"=2,"10-99"=3.4,"100-999"=4.8,">=1,000"=6.2,"Unavailable"=2.5),drop=FALSE)+
      ggplot2::scale_fill_manual(values=c("<10"="#df6b20","10-99"="#df6b20","100-999"="#df6b20",">=1,000"="#df6b20","Unavailable"="white"),guide="none",drop=FALSE)+
      ggplot2::guides(size=ggplot2::guide_legend(nrow=1,override.aes=list(fill=c(rep("#df6b20",4),"white"))))
  }
  if(!nrow(d))p<-p+ggplot2::annotate("text",x=-109,y=34,label=if(isTRUE(if(fire)c$fires$complete else c$reports$complete))"No mapped records in this window"else"Coverage unavailable / incomplete",size=4,colour="#52656d")
  p+ggplot2::theme(legend.position="none")
}
home_static_draw_table <- function(d,title,x,width=.46) {
  grid::pushViewport(grid::viewport(x=x,y=.245,width=width,height=.26))
  grid::grid.rect(gp=grid::gpar(fill="#f3f7f8",col="#d6e3e8"))
  grid::grid.text(title,x=.035,y=.93,just="left",gp=grid::gpar(fontface="bold",fontsize=12,col="#263e48"))
  step<-min(.075,.78/max(nrow(d),1L))
  for(i in seq_len(nrow(d))) {
    y<-.83-(i-1)*step
    grid::grid.text(d$label[i],x=.035,y=y,just="left",gp=grid::gpar(fontsize=10,col=d$color[i]))
    grid::grid.text(d$value[i],x=.965,y=y,just="right",gp=grid::gpar(fontsize=10,fontface="bold",col="#263e48"))
  }
  grid::popViewport()
}
home_static_figure <- function(c,path,thumbnail=FALSE,review=TRUE) {
  ragg::agg_png(path,width=if(thumbnail)960 else 2400,height=if(thumbnail)720 else 1800,res=if(thumbnail)80 else 200,background="white")
  on.exit(grDevices::dev.off(),add=TRUE);grid::grid.newpage()
  text<-function(s,y,size=11,bold=FALSE)grid::grid.text(s,x=.035,y=y,just="left",gp=grid::gpar(fontsize=size,fontface=if(bold)"bold"else"plain",col="#263e48"))
  text("Southwest Climate Watch | Recent reported impacts",.97,21,TRUE)
  text(paste("Past 30 days:",impact_synopsis_date_label(substr(c$window$start,1,10)),"-",impact_synopsis_date_label(c$window$date),"| 12 UTC endpoints; end excluded"),.929,12)
  status<-paste0("Arizona + New Mexico | Reports: ",if(c$reports$complete)"complete"else"PARTIAL", " | Wildfires: ",if(c$fires$complete)"covered"else"UNAVAILABLE",if(c$partial_demo)" | Partial-coverage demonstration"else"")
  text(status,.898,10)
  print(home_static_map(c),vp=grid::viewport(x=.27,y=.65,width=.48,height=.46))
  print(home_static_map(c,TRUE),vp=grid::viewport(x=.75,y=.65,width=.48,height=.46))
  grid::grid.text("Latest reported acres",x=.535,y=.438,just="left",gp=grid::gpar(fontsize=9,col="#263e48"))
  for(i in seq_len(5L)) {
    x<-.55+(i-1)*.09
    grid::grid.points(x=x,y=.407,default.units="npc",pch=21,size=grid::unit(c(2,3.4,4.8,6.2,2.5)[i],"mm"),
      gp=grid::gpar(col="#a84216",fill=if(i==5L)"white"else"#df6b20"))
    grid::grid.text(c("<10","10-99","100-999",">=1,000","Unavailable")[i],x=x+.012,y=.407,just="left",gp=grid::gpar(fontsize=8,col="#263e48"))
  }
  home_static_draw_table(home_static_table(c),"Reports by type",.27)
  home_static_draw_table(home_static_table(c,TRUE),"Wildfire discovery summary",.75)
  notes<-c("Fire sizes are latest reported acres, not 30-day burned area. Counts are records; missing coverage is not zero.",
    paste0("Sources: NWS / IEM; NIFC / IRWIN. Details: cales.arizona.edu/climate/watch/",if(review)" | Local historical review."else""))
  for(i in seq_along(notes))text(notes[i],.072-(i-1)*.025,9)
}
home_static_preview <- function(cases) {
  esc<-impact_synopsis_escape
  cards<-vapply(seq_along(cases),function(i){c<-cases[[i]];name<-paste0(c$window$date,"-",i)
    wy<-as.integer(substr(c$window$date,1,4))+(as.integer(substr(c$window$date,6,7))>=10L)
    explorer<-if(wy%in%c(2025L,2026L))paste0("https://cales.arizona.edu/climate/watch/daily-explorer/archive/wy",wy,"/")else"https://cales.arizona.edu/climate/watch/pages/daily-explorer.html"
    paste0('<section><p class="example">',esc(c$label),' &middot; Historical review</p><h2>Recent reported impacts</h2><p>Past 30 days &middot; ',
      esc(impact_synopsis_date_label(substr(c$window$start,1,10))),' &ndash; ',esc(impact_synopsis_date_label(c$window$date)),
      '</p><div class="card"><a class="thumbnail" href="',name,'.png" target="_blank" rel="noopener" aria-label="Open full-resolution 30-day impact map"><img src="',name,'-preview.png" width="960" height="720" alt="Storm-report and wildfire maps for the 30 days ending ',esc(c$window$date),'" loading="lazy"></a><div class="summary"><div class="counts"><p><strong>',c$reports$count,'</strong> available storm reports</p><p><strong>',c$fires$count,'</strong> wildfire discoveries</p></div><p class="coverage">Reports: ',if(c$reports$complete)'complete'else'PARTIAL',
      ' &middot; Wildfire coverage: ',if(c$fires$complete)'available'else'UNAVAILABLE','</p><p><a href="',name,'.png" target="_blank" rel="noopener">Open full-resolution map</a></p><p><a href="',name,'.png" download>Download PNG</a> &middot; <a href="',esc(explorer),'" target="_blank" rel="noopener">Explore records</a></p><p class="note">Fire sizes are latest reported acres, not 30-day burned area.',
      if(c$partial_demo)' This demonstration omits one day of reports; missing coverage is not zero.'else'',
      '</p></div></div></section>')},character(1))
  paste0('<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Home impact summary - local preview</title><style>body{font:16px/1.5 system-ui;color:#263e48;background:#f0f5f6;margin:0}main{max-width:1000px;margin:24px auto;padding:16px}section{background:white;border:1px solid #d5e2e6;border-radius:9px;padding:20px;margin:20px 0}h2{margin:0;font-size:23px}.example,.note,.coverage{font-size:13px;color:#526871}.card{display:grid;grid-template-columns:minmax(0,1.4fr) minmax(220px,1fr);gap:22px;align-items:center}img{display:block;width:100%;height:auto;border:1px solid #d5e2e6}.counts{display:flex;gap:20px}.counts p{margin:0}.counts strong{display:block;font-size:28px;color:#21667b}a{color:#096a87}@media(max-width:650px){.card{grid-template-columns:1fr}.counts strong{font-size:24px}section{padding:14px}}</style><main><p>Southwest Climate Watch &middot; Local Home-page layout</p><h1>30-day impact summary preview</h1><p>Historical cached examples. Click a thumbnail for the shareable full-resolution figure.</p>',paste(cards,collapse=""),'<p class="note">Explorer links open the related archive/current page; select the displayed date and 30-day window there. No site publication or daily setting has changed.</p><a href="index.html">Full-size figure gallery and coverage notes</a></main></html>')
}
build_home_impact_static_pilot <- function(pilot_dir="data/diagnostics/home-impact-maps-pilot",output_dir="data/diagnostics/home-impact-static-pilot") {
  started<-proc.time()[["elapsed"]];validate_home_impact_maps_pilot(pilot_dir)
  out<-impact_synopsis_output(output_dir);pilot_dir<-normalizePath(pilot_dir,winslash="/",mustWork=TRUE)
  if(out==pilot_dir||startsWith(out,paste0(pilot_dir,"/"))||startsWith(pilot_dir,paste0(out,"/")))stop("Keep static output separate from source pilot.")
  release<-impact_synopsis_read(file.path(pilot_dir,"release.json"))
  dates<-vapply(release$payload$cases[1:2],function(c)c$window$date,character(1))
  selected<-home_static_cases(release$sources,dates);cases<-selected$cases
  for(i in seq_along(cases)) {
    name<-paste0(cases[[i]]$window$date,"-",i)
    home_static_figure(cases[[i]],file.path(out,paste0(name,".png")))
    home_static_figure(cases[[i]],file.path(out,paste0(name,"-preview.png")),thumbnail=TRUE)
    for(fire in c(FALSE,TRUE))utils::write.csv(home_static_table(cases[[i]],fire),file.path(out,paste0(name,if(fire)"-fires.csv"else"-reports.csv")),row.names=FALSE)
  }
  esc<-impact_synopsis_escape
  cards<-vapply(seq_along(cases),function(i){n<-paste0(cases[[i]]$window$date,"-",i)
    paste0('<h2>',esc(cases[[i]]$label),'</h2><p><a href="',n,'.png" download>Download full-resolution PNG</a> | <a href="',n,'-reports.csv">Report summary CSV</a> | <a href="',n,'-fires.csv">Fire summary CSV</a></p><img alt="',esc(cases[[i]]$label),' summary map and table" src="',n,'.png">')},character(1))
  html<-paste0('<!doctype html><html lang="en"><meta charset="utf-8"><title>Shareable impact figures</title><style>body{font:16px system-ui;max-width:1100px;margin:30px auto;padding:16px;color:#263e48}img{width:100%;border:1px solid #ccd9de}h2{margin-top:35px}</style><h1>Static 30-day impact figures</h1><p>Local historical review. No downloads or publication. PNG figures include maps, tables, reporting dates, coverage and source notes.</p><details><summary>Coverage and interpretation</summary><p>Trailing 30-day windows start at 12 UTC and exclude the ending time. Counts are records, not unique storms or severity rankings; points may overlap. Storm-report event times may be estimated and rainfall durations differ. Wildfires are discoveries during the window; prescribed fires and carry-in fires are excluded. Discovery dates are not necessarily first-report dates. Latest acreage can include later revisions and is not period burned area or fire growth. Missing out dates do not establish ongoing burning. Partial-coverage examples omit one cached day in memory only; original caches are unchanged. Boundaries: maps package.</p></details>',paste(cards,collapse=""),'</html>')
  writeLines(enc2utf8(html),file.path(out,"index.html"),useBytes=TRUE)
  writeLines(enc2utf8(home_static_preview(cases)),file.path(out,"home-preview.html"),useBytes=TRUE)
  sha<-function(files)data.frame(path=files,sha256=vapply(files,function(p)digest::digest(file=p,algo="sha256",serialize=FALSE),character(1)),row.names=NULL)
  inputs<-unique(normalizePath(c(selected$files,file.path(pilot_dir,c("release.json","release-checksums.csv")),"R/home-impact-static-pilot.R"),winslash="/",mustWork=TRUE))
  utils::write.csv(sha(inputs),file.path(out,"input-checksums.csv"),row.names=FALSE)
  summary<-data.frame(status="READY",figures=length(cases),days=30L,requests=0L,png_bytes=sum(file.info(list.files(out,pattern="[.]png$",full.names=TRUE))$size),seconds=proc.time()[["elapsed"]]-started)
  utils::write.csv(summary,file.path(out,"build-summary.csv"),row.names=FALSE)
  saveRDS(list(pilot_dir=pilot_dir,sources=release$sources,dates=dates,cases=cases),file.path(out,"model.rds"))
  files<-list.files(out,full.names=TRUE);files<-files[basename(files)!="release-checksums.csv"]
  hashes<-sha(files);hashes$path<-basename(files);utils::write.csv(hashes,file.path(out,"release-checksums.csv"),row.names=FALSE)
  print(summary,row.names=FALSE);invisible(summary)
}
validate_home_impact_static_pilot <- function(directory="data/diagnostics/home-impact-static-pilot") {
  for(spec in c("input-checksums.csv","release-checksums.csv")) {
    h<-utils::read.csv(file.path(directory,spec),stringsAsFactors=FALSE)
    for(i in seq_len(nrow(h))) {
      p<-if(spec=="input-checksums.csv")h$path[i]else file.path(directory,h$path[i])
      if(!file.exists(p)||digest::digest(file=p,algo="sha256",serialize=FALSE)!=h$sha256[i])stop("Missing or changed static figure input/output: ",p)
    }
  }
  model<-readRDS(file.path(directory,"model.rds"));validate_home_impact_maps_pilot(model$pilot_dir)
  replay<-home_static_cases(model$sources,model$dates)$cases
  canonical<-function(x)as.character(jsonlite::toJSON(x,auto_unbox=TRUE,null="null",na="null",digits=NA))
  stopifnot(identical(canonical(replay),canonical(model$cases)),all(vapply(model$cases,function(c)c$window$days==30L,logical(1))))
  preview<-paste(readLines(file.path(directory,"home-preview.html"),encoding="UTF-8",warn=FALSE),collapse="\n")
  stopifnot(identical(charToRaw(enc2utf8(preview)),charToRaw(enc2utf8(home_static_preview(replay)))))
  for(i in seq_along(model$cases)) {
    stem<-paste0(model$cases[[i]]$window$date,"-",i)
    stopifnot(file.exists(file.path(directory,paste0(stem,".png"))),file.exists(file.path(directory,paste0(stem,"-preview.png"))))
  }
  for(i in seq_along(model$cases))for(fire in c(FALSE,TRUE)) {
    path<-file.path(directory,paste0(model$cases[[i]]$window$date,"-",i,if(fire)"-fires.csv"else"-reports.csv"))
    actual<-utils::read.csv(path,stringsAsFactors=FALSE,colClasses="character")
    expected<-home_static_table(model$cases[[i]],fire)
    stopifnot(identical(actual,as.data.frame(lapply(expected,as.character),stringsAsFactors=FALSE)))
  }
  print(data.frame(status="PASS",figures=length(model$cases),requests=0L,summary_tables_match=TRUE),row.names=FALSE)
  invisible(TRUE)
}
