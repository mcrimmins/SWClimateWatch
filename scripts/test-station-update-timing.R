# Offline regression suite; synthetic stations and mocked refresh/publication.
local({
  previous<-options(swc.timing.test.filter=paste0("^(station-update-timing|acis-station-explorer-prototype|acis-station-site|",
    "station-history-daily|acis-station-temperature-normals|acis-station-monthly-climatology|",
    "conditional-fingerprint|workflow-timing|deploy-site-s3|daily-publish|daily-update|update-enabled-prism-maps|streamflow42-production)$"))
  on.exit(options(previous))
  source("scripts/test-update-cycle-timing-staging-env.R")
  message("PASS: station substage timings preserve values, JSON output, refresh failures and last-good snapshot protection.")
})
