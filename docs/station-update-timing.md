# Station update substage timing

Implemented locally December 4. This adds observations only: it does not change
station selection, data requests, refresh windows, calculations, reference-cache
policies, quality screening, history eligibility or snapshot replacement rules.
Production and staging VM code/settings have not been updated for this increment.

## Local offline tests and report demonstration

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/test-station-update-timing.R")

# Optional: real summary/reference functions on two tiny synthetic stations.
source("scripts/demo-station-update-timing.R")
options(swc.station.timing.path = station_timing_demo_path)
source("scripts/review-station-update-timing.R")
View(station_timing_review$categories)
View(station_timing_review$stations)
View(station_timing_review$spans)
```

The tests use synthetic inputs, temporary references/snapshots and mocked service
responses. No real ACIS requests, notifications, site rendering or uploads occur.
The runner isolates inherited operational VM flags (including station history),
notifications and credentials in the test R process, restoring them afterward.
It includes the station explorer/site/history, normals/monthly-reference,
fingerprint, daily publisher, deployment and timing regression suites.

Coverage includes identical station-summary values and byte-identical chart
JSON with timing off/on; preserved isolated refresh failures; audit failures
preventing final staging; and candidate-validation failure preserving the last
good snapshot. Existing atomic-stage/history and publication-gate tests also
remain active. Expected final message:

```text
PASS: station substage timings preserve values, JSON output, refresh failures and last-good snapshot protection.
```

The demo calls summary and chart-reference functions on invented observations
for two station UIDs (one fresh, one missing). It writes private reference caches,
detail JSON and a timing CSV under a new uniquely named directory in
`data/diagnostics/station-update-timing/`. It does not use operational station
caches, generate actual station pages or render seasonal maps. The toy data
lacks enough history for normal production comparisons. Its durations show the
report format, not production throughput or measured savings.

## New measurements

All measurements use the existing shared START/END timing format and inherited
run/parent identifiers. Stage labels beginning `station.` include:

- Module loading, inventory/cache reading and refresh planning.
- Each scheduled station's observation refresh and subsequent cache reload.
- Per-station hot/warm threshold preparation, freeze reference and selected-period
  summaries, within per-station summary parents.
- Daily chart data, temperature normals, temperature/precipitation records,
  monthly reference preparation, reference validation and JSON writing, within
  per-station chart parents.
- Seasonal plot generation, initial page generation, geometry conversion,
  coverage calculation and Explorer-data serialization.
- Publication-audit input reads, screening calculations, report output and
  screened-page generation.
- Historical annual-chunk generation, copying and integration validation.
- Source/previous/candidate snapshot validations, asset/detail/history copies,
  browser-asset versioning and the existing atomic staging operation.

The complete ordinary daily station parent remains `Station update`; the new
children explain its work. Raw stage/UID parent durations overlap their
descendants and must not be added together. Categories ending `-total` represent
parent scopes. The station report subtracts each span's direct child durations
before grouping categories or UIDs, and reports wrapper residuals separately.
Residuals include uninstrumented glue code and timing/logging overhead, not just
climate calculations. The instrumented observations carry UID numbers, not
service request contents, API keys or station observation payloads.

## Review real staging evidence later

After an explicitly selected full staging timing run, point the read-only viewer
at that run's event CSV:

```r
options(swc.station.timing.path = "path/to/the/staging/events.csv")
source("scripts/review-station-update-timing.R")
```

It defaults to the most recently recorded run; select another with
`options(swc.station.timing.run = "exact-run-id")`. It prints category totals,
the slowest 15 station UIDs and any incomplete spans. Keep normal new-date and
cached/catch-up runs separate before choosing changes. Timers add file/logging
overhead; no speedup is claimed by instrumentation. No full station rebuild or
VM command is needed for the local checks above.

## Full 62-station staging timing cycle

After local acceptance, commit the paths in
`scripts/station-update-timing-files.txt` and update only the staging checkout to
that exact pushed commit, preserving tracked generated changes under the staging
daily lock. No station or archive cache bundle needs to be transferred: the
accepted staging inputs are reused/refreshed by the normal daily workflow.

Run `bash scripts/profile-update-cycle-staging.sh`. It now runs the expanded
offline station regression suite before measurement, then performs the full
staging daily cycle with the existing temporary timing configuration. The exact
staging checkout/destination/state guards, momentary production-lock probe,
production code/configuration comparison and retained-archive checks are unchanged.
If production is active, the measurement stops; retry when it has finished and
avoid the next scheduled production start. The probe does not hold a production
lock or prevent a later independent scheduled job.

The measured station UID set must match all 62 IDs in the staged station table,
with complete summary, chart, seasonal, audit and atomic-stage/candidate-validation
measurements. Existing site validators still determine data/publication validity.
The report may include FAILED observation-refresh spans if a source failed but
the existing quality rules accepted dated retained data; timing instrumentation
does not turn such data into current observations.

The existing printed `timing-reports.tar.gz` now also contains
`station-categories.csv`, `station-uids.csv`, `station-spans.csv` and
`station-review.txt`. Timing tests and cached monthly reconciliation run outside
the measured daily span. Staging may have catch-up work; do not compare it directly
to a cached rerun or claim a speed improvement from the instrumentation.

Expected final message:

```text
PASS: full staging daily timing run published and verified; production code and configuration unchanged.
```

Review `station-review.txt` and share the compact report bundle. Nothing in this
step updates production's checkout, permanent settings or S3 prefix.
