# Smaller-watershed Streamflow: local eligibility and workload pilot

This isolated assessment screens 12 candidates (six Arizona, six New Mexico).
It does not change the accepted 32-gauge roster, daily settings, staging or
production. Candidate, regional-control and expanded states are separate under
`data/diagnostics/streamflow-small-watershed-pilot`; missing public caches are
copied into private `data/raw/streamflow-small-watershed-pilot` caches.

## Initial coverage, through November 29, 2026

Follow-up: the user completed all three keyed live comparisons. All passed,
with expanded refreshes taking 15.10-26.88 seconds and 2.70-13.01 added seconds.
All ten eligible candidates are retained for the isolated 42-gauge staging
review. See [selection and staging guide](streamflow-expansion-staging.md).

Ten sites passed the existing recent numeric observation, primary discharge
series and historical-support checks. Wet Beaver Creek was stale (last numeric
observation October 31); Rio Nambe had no numeric observations in the 90-day
window. All 12 remain visible in the coverage table. Eligibility does not
guarantee every day is numeric, establish an unregulated record, or approve a
final production roster. The historical gate uses at least 330 supported
calendar days and at least 30 approved samples for the latest observation's
calendar day; it does not require 30 complete years.

NOAA reference checks found six matched sites, five without a NWPS record and
one out of service. Threshold and impact counts are reference availability,
not a current flood assessment. Daily means can obscure short flood peaks.
Watershed disturbance, diversions and redundancy review remain selection tasks.

## Run locally

Configure `USGS_API_KEY` privately in your R environment before live assessment
or benchmarking. Do not put a key in project scripts, Git, command history or
chat. USGS documents free keys and the `X-Api-Key` header at
<https://api.waterdata.usgs.gov/docs/ogcapi/keys/>. The existing client sends
the environment value in that header. Anonymous quota was exhausted during
the first pilot timing attempt; its incomplete timings are not accepted.

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
stopifnot(nzchar(Sys.getenv("USGS_API_KEY")))
options(swc.streamflow.download = TRUE, swc.small.flow.trials = 3L)
source("scripts/assess-small-watershed-streamflow.R")
source("scripts/benchmark-small-watershed-streamflow.R")
source("scripts/test-small-watershed-streamflow.R")
source("scripts/preview-small-watershed-streamflow.R")
```

Assessment reuses cached metadata/statistics and checkpoints. The default date
is yesterday; set `options(swc.small.flow.cutoff = as.Date("2026-11-29"))` to
repeat a fixed cutoff. Benchmarking defaults to the saved assessment date so
midnight does not change its comparison. A rerun is safe after a source error.

To review the already-built coverage and candidate preview without requests:

```r
source("scripts/test-small-watershed-streamflow.R")
source("scripts/preview-small-watershed-streamflow.R")
```

The preview uses port 8811 and the existing map, linked table, daily CSV and
7-/30-/90-day hydrographs. The candidate group is selected initially. The
regional and combined groups become available after the expanded build. The
coverage table is collapsed by default and retains excluded candidates.

## Compare workload and review outputs

The benchmark compares the isolated 32-gauge control against the control plus
all currently qualified candidates (initially 42 total). Three paired live
checks alternate which network runs first, using the same completed cutoff and
14-day revision window. These measure warm revision checks, not a new daily
cutoff or full website render. Bootstrap, metadata/statistics work and cache
replay are reported separately and never qualify as incremental timings.

Each pair must have complete source refreshes, no cold reference/bootstrap
requests, both arms within 60 seconds, no more than 15 added seconds and at
most 60 requests in the expanded arm. Rate limiting stops remaining work and
saves gauge diagnostics plus `benchmark-interruption.csv`. Earlier saved
pairs may remain from a previous invocation; inspect dates and completeness.
Resolve the quota before retrying; no partial result establishes a pass.

```r
root <- "data/diagnostics/streamflow-small-watershed-pilot"
View(read.csv(file.path(root, "eligibility.csv")))
read.csv(file.path(root, "assessment-summary.csv"))
read.csv(file.path(root, "noaa-availability.csv"))
read.csv(file.path(root, "benchmark-pairs.csv"))
```

`trial-*-*-gauges.csv` retains per-gauge outcomes. Use
`scripts/replay-small-watershed-streamflow.R` only for offline expanded-network
review; it is explicitly not a live performance benchmark. Nothing publishes.

After complete live pairs pass, choose the final additions based on coverage,
data quality and geographic value, then prepare a separate staging release.

