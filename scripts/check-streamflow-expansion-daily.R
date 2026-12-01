source("R/streamflow-expansion-daily.R")
source("R/streamflow-flood-daily.R")
check_streamflow_expansion_daily(flood_check_run_date(commandArgs(trailingOnly=TRUE)))
