# Combined Streamflow and flood context: staging release

Status: implemented and tested locally November 28, 2026; full staging daily
trial and user review required before production promotion.

## Accepted scope

Keep the existing 32 USGS gauges (30 with historical percentile support and two
observations-only gauges). The November 28 NOAA assessment found 29 verified
matches, 22 threshold locations and 18 impact-description locations. Missing
NOAA matches stay unavailable; nearby gauges are never substituted.

The standard Explorer uses **one collapsed Streamflow and flood context section**
for the map, gauge controls, hydrograph, linked daily statistics, flood details,
coverage table and source notes. Nested gauge, flood-detail and coverage tables
also start collapsed. Opening the section lazily loads the same small shared
widget for current conditions and both archive years. Jump navigation remains.

## Daily update and date contract

Enable `SWC_STREAMFLOW_FLOOD=true` together with `SWC_STREAMFLOW=true` and
`SWC_DAILY_CONNECTED=true`. No additional cron job is required.

The existing Streamflow updater first refreshes the 90-day USGS data. Flood
context then makes one regional NOAA inventory request for observed status and
rotates at most five reference-detail refreshes, prioritizing missing/oldest
records. References at least one day old are eligible; normal daily runs rotate
the whole network within seven runs. The NOAA step shares a 30-second source
budget, a maximum of six requests and a 15-second per-request limit. This is
additional to the existing bounded USGS update. First seed the reference cache
so a 32-gauge bootstrap never happens during a daily run.

The implemented daily path was tested live locally: one request, 29 matched
locations, 5.3 seconds. Offline replay took about one second. Reference-rotation
tests verify that five detail requests plus one inventory request remain within
the six-request cap. Actual VM timing remains a staging acceptance check.

- Exact USGS ID/state/coordinate agreement establishes the NOAA location.
  Subsequent inventory observations must agree with that verified location,
  state and coordinates. Reference records' embedded observations and all
  forecast statuses are discarded; the regional **observed** inventory is the
  only snapshot source.
- The NOAA snapshot is separately dated. It appears only when the Explorer is
  on the latest available Explorer date within the USGS window. The connected
  catalog supplies this date, so differing PRISM/USGS lags do not make the
  current view appear historical. The snapshot can be newer than that daily
  map date and is labeled as such; it is not a daily mean.
- Earlier dates within the USGS window show their dated daily hydrographs.
  Current NOAA stage/discharge values, threshold comparisons and discharge
  overlays are hidden. Reference tables can still be opened, explicitly labeled
  current references rather than historical observations or threshold history.
- Dates outside the 90-day flow window show the existing unavailable notice.
  The flood-availability table is hidden too. No other date is substituted.
- Reference levels in feet never enter a cfs chart. Optional discharge reference
  lines remain off by default and never classify daily means as flood peaks.

Verified flood snapshots live under `data/diagnostics/streamflow-flood-daily`.
The updater checks and seals a candidate before preserving the previous release
and promoting it. Source failures retain verified data, record PARTIAL and retry
next run. Stale/mismatched observed data is not assessed. A failed overall refresh
also disables observation comparisons in the published widget. First enablement
without all 32 verified reference responses is withheld until seeding completes.

Site-only rendering reads the verified release without NOAA requests. The
containing connected-release seal covers all adapted/versioned widget files and
current/archive frame entries before publication. Immutable archive assets stay
unchanged.

## Laptop: build, validate, preview and export

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/build-daily-explorer-flood-context.R")
source("scripts/test-streamflow-flood-daily.R")
source("scripts/test-daily-explorer-streamflow.R")
source("scripts/preview-daily-explorer-streamflow.R")
source("scripts/export-streamflow-flood-staging.R")
```

Local preview: <http://127.0.0.1:8807/>. This combined build uses the existing
USGS snapshot and verified NOAA caches, writes diagnostics only, and makes no
source requests. If references have not been assessed, first run
`scripts/assess-streamflow-flood-context.R`. To request a new NOAA detail snapshot,
set `options(swc.flood.download=TRUE, swc.flood.refresh=TRUE)` before that assessment.
Then rerun the combined build. Standalone pilot commands remain documented in
[the pilot guide](streamflow-flood-context-pilot.md).

The new transfer files are:

- `data/diagnostics/streamflow-flood-transfer/swc-streamflow-flood-seed.tar.gz`
- The matching `.tar.gz.sha256` sidecar.

The November 28 bundle is about 61 KB compressed (66 public NOAA JSON/marker
files). It contains no USGS data, archive maps, executables or credentials. The
VM already has the accepted USGS seed/state; do not transfer or reimport those.
Tar entry types/paths, complete marker pairs, manifest sizes, endpoint identities
and checksums are verified before import. Newer verified VM cache pairs are
retained; differing older pairs are backed up before replacement.

## VM: full staging daily trial

After checking out the pushed commit in the staging project and transferring
both seed files to `/home/crimmins/incoming`:

```bash
bash -n scripts/test-streamflow-flood-staging.sh &&
bash scripts/test-streamflow-flood-staging.sh \
  /home/crimmins/incoming/swc-streamflow-flood-seed.tar.gz
```

The script imports under the staging lock, tests safeguards and browser
controllers, releases that lock before invoking the normal lock-owning runner,
and performs the full readiness check plus daily update using a temporary
configuration. The config enables all three required flags only for this run;
permanent environment files and production are unchanged.

It checks for a new flood workflow report (to detect a lock-skipped run), verifies
both archive release markers are retained, and checks source/rendered Streamflow,
NOAA payloads, the single collapsed container, versioned assets and release
seals. Require a current-day live READY result within the six-request cap before
production promotion.

Once imported, a retry can use `--cached` instead of the seed path. That skips
cache import; the full daily trial still performs its normal live source checks.

```bash
Rscript scripts/check-streamflow-flood-daily.R
cat data/diagnostics/streamflow-flood-daily/workflow-status.csv
```

The checker defaults to today's run date. When reviewing a completed run after
midnight, specify its actual date explicitly, for example:

```bash
Rscript scripts/check-streamflow-flood-daily.R --run-date 2026-11-28
```

This verifies that completed run's READY/live status, request budget, sealed
release, matching workflow timestamps and source/rendered files. It does not
refresh NOAA observations or claim that yesterday's run happened today. A date
mismatch alone does not mean the completed source refresh failed.

Review the **standard** staging Daily Explorer, not the old isolated
`streamflow-trial/` page. Check latest date, a prior date within 90 days and both
completed archive years; verify the collapsed grouping, absent historical NOAA
observation values, optional cfs overlays and stage-only/missing-data cases.

Keep `data/raw/nwps-flood-context`,
`data/diagnostics/streamflow-flood-daily`, the existing USGS raw/statistics caches,
`data/diagnostics/streamflow-network-pilot/state` and
`data/diagnostics/streamflow-daily` out of pilot cleanup. They support the
operational release. Transfer-package cleanup is a later verified step.
