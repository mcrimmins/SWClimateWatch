# Station monsoon and water-year summary presets: local pilot

December 15 follow-up: [reference reuse and new-day benchmarking](station-summary-presets-reuse.md)
now provides the optimized local engine. Its real cached one-day advance took
27.97 seconds across all 62 stations and matched this pilot's validated fresh
control. Preserve this original control directory; use the reuse scripts for
the next workload review. The historical 564.39-second fresh calculation below
is retained as evidence, not the optimized update time.

December 15, 2026. The existing five rolling periods are retained. Two presets
are added in an isolated local viewer; no standard station assets, observation
caches, daily settings or remote site are changed.

Run in RStudio from the project root:

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/test-station-summary-presets-pilot.R")
source("scripts/build-station-summary-presets-pilot.R")
source("scripts/validate-station-summary-presets-pilot.R")
source("scripts/preview-station-summary-presets-pilot.R")

root <- "data/diagnostics/station-summary-presets-pilot"
read.csv(file.path(root, "build-summary.csv"))
read.csv(file.path(root, "workload.csv"))
```

The preview serves localhost on port 8786. It serves the diagnostics parent
directory so the unchanged seasonal-history panel can reuse the existing local
Station Conditions files. This avoids copying over 16,000 unrelated history
files into the pilot. The pilot contains its own map/table and selected-station
detail files. Browser basemap tiles require internet; station summaries and
details are local. Build, validation and workload measurements make zero source
requests. The R test and validation scripts use the existing project Node finder.

## Period rules

- Monsoon starts June 15. During June 15–September 29, show the current monsoon
  to date; on September 30 it is complete. Outside the season, show the latest
  completed June 15–September 30 period with the year and dates explicit.
- Water year begins October 1 of the snapshot's water year and ends at the
  verified snapshot. October–December belongs to the following ending year.
- Snapshot identity and cache freshness stay distinct from the selected
  period's endpoint. Map headings, popups, selected daily charts and CSVs use
  the selected period's true end; completed monsoon excludes subsequent days.
- Observed totals include February 29. Reference windows use February 28 in
  non-leap years and February 29 in leap years. Historical comparisons exclude
  the observed ending year and later years.
- Existing completeness, flags, trace/zero, accumulated-precipitation and
  temperature-pairing guards are retained. Departures need at least 15 eligible
  1991–2020 periods; ranks/percentiles need at least 25 eligible earlier years.
- Freeze statistics remain based on the snapshot's October–March season,
  independently of summary selection. Existing baseline freeze results are
  reused for the two new presets.

## Workload interpretation

The actual local build used the cached **November 3, 2026** snapshot: 62
stations, seven periods and 434 station-period rows. Monsoon is the completed
June 15–September 30, 2026 period; water year 2027 is October 1–November 3,
2026. Fresh added calculations took **564.39 seconds (9.4 minutes)**:
284.67 seconds for monsoon and 279.72 seconds for water year. Total initial
build time was 641.72 seconds, with zero requests. This is substantial extra
calculation work on the laptop; review reference reuse before daily integration
and measure on the VM before making a production runtime claim.
An identical-input repeat reused the validated calculation model, preserved
the numerical summaries and finished in 82.97 seconds with zero requests.
This demonstrates unchanged-input reuse, not reuse after a new daily append.

Validation passed all 248 new-preset value/status checks, existing rolling
summary values, and agreement between copied daily chart/export observations
and all station caches. The regression suite passed 28 R assertions; three
Node tests passed against the generated browser assets, including matching
period endpoints and actual station CSV row counts.

The default calculation reuses the existing five-period snapshot at the same
cached date and measures the two added summaries across all 62 stations.
`workload.csv` reports monsoon and water-year calculation seconds separately.
`added_seconds` measures both new calculations, with the common freeze result
reused. Baseline and expanded-total seconds are unavailable when the baseline
is reused; this is explicit, not a zero-time claim. These figures
exclude observation refresh, full daily chart/reference production, rendering
the entire site and upload. They measure this implementation's extra summary
work, rather than claiming an end-to-end VM runtime. Threshold setup for each
new preset is included; later integration may share more of that setup.

Rebuilding identical inputs reuses a verified summary cache. Its original
calculation timings remain in `workload.csv`; `build-summary.csv` identifies
reuse and reports the current local build duration. Input changes invalidate
the cache. Do not interpret a reused build as a fresh calculation benchmark.

For an explicit fresh benchmark (one trial by default):

```r
options(swc.station.presets.trials = 1L)  # optionally 3L
options(swc.station.presets.benchmark.baseline = FALSE)
source("scripts/benchmark-station-summary-presets-pilot.R")
station_summary_presets_benchmark
source("scripts/validate-station-summary-presets-pilot.R")
```

The benchmark recalculates from cached observations and writes
`benchmark-trials.csv`; it does not fetch observations or publish. Run it
separately from the first build only if additional timing trials are wanted.
Set `swc.station.presets.benchmark.baseline = TRUE` to also recalculate the
existing five periods. This can take substantially longer; then
`expanded_seconds` reports measured baseline plus added calculations.

Review all seven periods, multiple stations and metric choices, date headings,
completed monsoon daily charts/exports, quality labels and station selection
when changing presets. Staging and daily integration remain separate steps
after local correctness and workload acceptance.
