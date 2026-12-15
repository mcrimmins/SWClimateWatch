# Station summary presets: isolated staging and VM workload checks

December 15, 2026: the user accepted the local monsoon/water-year presets and
reference reuse, and requested staging testing. This trial does not replace
standard Station Conditions or enable daily preset calculations. Production is
unchanged. Standard station assets and both permanent configurations are
checked unchanged before publishing the isolated prefix.

## Laptop

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/test-station-summary-presets-reuse.R")
source("scripts/test-station-summary-presets-staging.R")
```

Commit/push only `scripts/station-summary-presets-staging-files.txt`. It includes
the previously uncommitted local pilot/reuse work and the staging wrapper;
unrelated unfinished files stay outside the commit.

**No cache files or transfer bundle are needed.** The VM already has the 62
station observation caches and its standard verified station snapshot. It
builds references with its own code/data and current cached station date rather
than importing the laptop's November 3 snapshot or Windows cache fingerprints.

## VM staging

Check out the exact laptop commit in
`/home/crimmins/RProjects/SWClimateWatch-staging`, preserving any generated or
unfinished checkout changes under the staging lock. Then run:

```bash
bash -n scripts/test-station-summary-presets-staging.sh &&
bash scripts/test-station-summary-presets-staging.sh
```

The runner:

1. Checks the exact staging destination/state and acquires the staging daily lock.
2. Confirms local rendered station data matches the accepted S3 station CSV.
3. Runs offline regression and staging guard/resource tests.
4. Builds fresh preset controls from VM observations without ACIS requests.
   Repeated runs may reuse unchanged verified controls. Fresh control work and
   its independent validation can take several minutes; this is not the steady
   added daily workload.
5. Benchmarks the last two actual cached dates across all 62 stations. Each
   trial starts a new private reference cache, advances one day, and replays.
   New-day values, statuses, ranks, samples and dates must match fresh controls.
6. Builds the optimized 434-row viewer and checks source/control seals, browser
   syntax, actual CSV endpoints and all 62 station-detail identities.
7. Copies only the validated trial viewer/resources into a versioned private
   release, rewrites the seasonal iframe to the unchanged standard staging
   seasonal page, and uploads only `stations/summary-presets-trial/`, without
   deletion. The entry redirect is uploaded after checking the release marker.

The existing local prototype, rendered page and published standard station data
must share a snapshot/roster. If they differ, finish the normal staging
publication first rather than mixing newer trial data with older borrowed
seasonal panels. Another staging job causes a clean stop; wait and retry.

Review:
`https://cales.arizona.edu/climate/watch-staging/stations/summary-presets-trial/`

Check all seven periods, monsoon year/end date, water-year-to-date start,
multiple stations, metrics, rankings/extremes, daily charts, CSV date limits,
missing/zero labels, the independent seasonal panel and narrow layout.

## Workload interpretation and read-only checks

```bash
Rscript scripts/check-station-summary-presets-staging.R
Rscript -e 'print(read.csv("data/diagnostics/station-summary-presets-staging/benchmark/new-day-benchmark.csv"),row.names=FALSE); print(read.csv("data/diagnostics/station-summary-presets-staging/benchmark/benchmark-context.csv"),row.names=FALSE)'
```

Use the same staging environment as the runner for the checker. `new_day`
seconds measure the added engine with observations already loaded; input/control
checking is separate. Expect 62 reference hits and no reference builds on the
one-day advance, and completed-monsoon reuse when its window has not changed.
Water year recalculates at the new endpoint. Replay should reuse both presets.
Every phase must report zero requests and successful exact-control comparison.
Initial setup, fresh control calculation, independent validation and page
preparation are separate costs. There is no invented runtime acceptance limit;
review the VM timings before enabling new daily work.

The user measured 38.05 seconds for a laptop new-day advance and 14.19-second
replay, compared with the earlier local run of 27.97/9.48 seconds. These are
local observations, not VM guarantees. Full staging daily integration follows
separately after this isolated trial is accepted.
