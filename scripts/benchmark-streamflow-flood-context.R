source("R/streamflow-flood-context.R")
streamflow_flood_inventory_benchmark<-benchmark_flood_context_inventory(
  download=!identical(getOption("swc.flood.download",TRUE),FALSE),
  refresh=isTRUE(getOption("swc.flood.inventory.refresh",TRUE)))
message("One-inventory workload benchmark only. The viewer snapshot and daily workflow were not changed.")
