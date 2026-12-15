# Station presets: local reference reuse and new-day benchmark

This extends the local monsoon/water-year pilot only. Standard station files,
source observation caches, daily settings and remote sites are unchanged.

## Reuse rules

Each station has a verified historical index containing cumulative valid-day
counts, cumulative values, temperature-gap guards and the existing calendar-day
90th-percentile temperature thresholds. Historical comparison windows query
that index rather than repeatedly aligning and scanning the full observation
record. Calculation results retain the original QC and sample requirements.

Reference identity includes the reviewed calculation code, UID, historical
cutoff, relevant observed values and QC fields. A new observation outside the
historical reference years does not rebuild that index. A historical revision
or reference-year rollover invalidates the affected station's index.

Summary identity additionally includes the selected period's start/end dates,
its observations and quality fields, and whether the cache reaches its end.
Completed monsoon can therefore survive a later water-year append. An active
water-year period advances to its new endpoint without rebuilding historical
references. Current-season revisions rebuild affected summaries. Corrupt or
unverified cache files are rebuilt. Snapshot/cache metadata and shared freeze
statistics are applied separately from the reusable period calculations.

The historical samples follow the existing Station Conditions convention:
matching windows labeled by endpoint calendar year. Full-season charts retain
their separate season-ending-year catalogs. February 29 retains observed leap
precipitation and matches February 28 only in non-leap reference years.

## Test and benchmark in RStudio

Measured on the laptop for November 2 → November 3, 2026 across all 62 stations:

| Phase | Seconds | Reference indices built | Monsoon summaries reused | Water-year summaries built |
| --- | ---: | ---: | ---: | ---: |
| Initialize previous day | 197.31 | 62 | 0 | 62 |
| Advance one real cached day | 27.97 | 0 | 62 | 62 |
| Replay same day | 9.48 | 0 | 62 | 0 |

All phases made zero source requests. Both later phases reused all 62 reference
indices. The new-day and replay outputs matched all fields of the independently
validated fresh control. Input/control verification and loading took a separate
7.86 seconds. The reuse-specific suite passed 37 R assertions, including full
row comparisons at June 15, September 30, October 1 and leap transitions, in
addition to the original 28 assertions and CSV checks.

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/test-station-summary-presets-reuse.R")

options(swc.station.presets.reuse.trials = 1L)  # optionally 3L
source("scripts/benchmark-station-summary-presets-new-day.R")
source("scripts/validate-station-summary-presets-reuse.R")

root <- "data/diagnostics/station-summary-presets-reuse"
read.csv(file.path(root, "new-day-benchmark.csv"))
read.csv(file.path(root, "benchmark-context.csv"))
```

The benchmark uses the last two **actually cached** dates: the earlier day is
initialized from observations clipped at that date, then advanced to the latest
cached day. With the current laptop cache this is **November 2 → November 3,
2026**, not an invented November 4 observation. It tests all 62 stations and both
presets, followed by same-day replay. Each trial has a new private cache
directory, making setup versus reuse counts explicit. No source requests occur.

Every new-day output field is compared with the original independently
validated fresh pilot at the latest cached cutoff. That control's files and
inputs are checked before use. The original 564.39-second calculation is not
rerun silently: `control_recalculated_this_run=FALSE` records its origin.
Numerical comparisons use a 1e-10 tolerance; statuses, sample sizes, ranks,
dates and labels must agree. Same-day replay must also match.

Read `seconds` by phase: `seed_previous_day`, `new_day`, `same_day_replay`.
`reference_built`/`reference_hits` distinguish reference preparation from reuse;
the monsoon/water-year counters distinguish each summary's reuse/recalculation.
The separate `input_read_seconds` includes source/control checking and loading.
Phase timings measure the **added preset engine with observations already
loaded**, excluding the unchanged five-period update, observation requests,
shared freeze calculation, detail/reference publication, site rendering and
uploads. They are local measurements, not a promise of VM or end-to-end savings.

## Optional updated local preview

```r
options(swc.station.presets.reference.cache =
  readRDS("data/diagnostics/station-summary-presets-reuse/verified-model.rds")$cache_directory)
source("scripts/build-station-summary-presets-reuse-preview.R")
source("scripts/validate-station-summary-presets-reuse-preview.R")
source("scripts/preview-station-summary-presets-pilot.R")
read.csv(file.path(getOption("swc.station.presets.output"), "workload.csv"))
```

This builds in `data/diagnostics/station-summary-presets-reuse-preview` and uses
per-reference/per-period reuse on every build. The whole-snapshot shortcut is
bypassed deliberately, so `summary_cache_reused` from the original builder is
not the reuse indicator here; use the detailed counters in `workload.csv`.
The original pilot/control directory is preserved. Preview setup and copying
are separate from the added calculation workload.
The measured preview build took 85.84 seconds overall, including existing cache
loading/schema checks, geometry, assets and serialization; its added engine
work took 8.89 seconds with all references and both preset summaries reused.
All 434 preview rows and generated CSV/browser endpoint checks passed. This
preview setup time is not the measured added daily calculation time.

The R tests compare prepared samples and full rows with the original methods,
including leap days, missing days and temperature gaps, and exercise appends,
revisions and damaged-cache fallback. Staging and automatic daily integration
remain separate after local correctness and workload acceptance.
