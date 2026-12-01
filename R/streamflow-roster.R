# Explicit rollout switch: existing production stays on its accepted roster.
source("scripts/load-streamflow-network.R")
streamflow_active_sites <- function(network=Sys.getenv("SWC_STREAMFLOW_NETWORK","regional32")) {
 if(!network%in%c("regional32","expanded42"))stop("SWC_STREAMFLOW_NETWORK must be regional32 or expanded42.")
 base<-streamflow_network_sites()
 if(network=="regional32")return(base)
 review<-read.csv("config/streamflow-expansion-review.csv",stringsAsFactors=FALSE)
 if(nrow(review)!=10L||anyDuplicated(review$id)||any(review$id%in%base$id)||!all(review$decision=="STAGE"))stop("Invalid reviewed expansion roster.")
 states<-c("AZ","AZ","AZ","AZ","AZ","NM","NM","NM","NM","NM")
 extra<-data.frame(id=review$id,state=states,river=c("Sabino Creek near Tucson","Rincon Creek near Tucson","East Verde River near Childs","Aravaipa Creek near Mammoth","Chevelon Creek near Winslow","Rio Hondo near Valdez","Tesuque Creek above diversions","Rio Mora near Terrero","Rio Ruidoso at Hollywood","Mogollon Creek near Cliff"),role=review$geographic_value,management_note=review$management_note)
 # Keep identities tied to the reviewed version, rather than CSV row position alone.
 expected<-paste0("USGS-",c("09484000","09485000","09507980","09473000","09398000","08267500","08302500","08377900","08387000","09430600"))
 if(!identical(extra$id,expected))stop("Review roster order/identities changed; reassess before rollout.")
 rbind(base,extra)
}
streamflow_active_ids <- function() streamflow_active_sites()$id
streamflow_reference_limit <- function(gauges=nrow(streamflow_active_sites())) max(5L,as.integer(ceiling(gauges/7)))
streamflow_flood_request_limit <- function() 1L+streamflow_reference_limit()
