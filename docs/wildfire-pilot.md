# AZ/NM wildfire events: local coverage and workload pilot

November 29, 2026: local implementation, source assessment, build, cache replay,
current-only live benchmark, R/JavaScript checks and desktop browser review are
complete. User review is pending. No staging, production, Explorer integration,
daily environment settings or operational cache files have been changed.

## Sources and interpretation

Use the public [NIFC fire data](https://www.nifc.gov/fire-information/maps),
specifically these regional queries against the NIFC ArcGIS services:

- [Current incident locations](https://services3.arcgis.com/T4QMspbfLg3qTGWY/arcgis/rest/services/WFIGS_Incident_Locations_Current/FeatureServer/0).
- [Incident records](https://services3.arcgis.com/T4QMspbfLg3qTGWY/arcgis/rest/services/WFIGS_Incident_Locations/FeatureServer/0).
- [Interagency perimeters](https://services3.arcgis.com/T4QMspbfLg3qTGWY/arcgis/rest/services/WFIGS_Interagency_Perimeters/FeatureServer/0).
- [Dated daily perimeters](https://services3.arcgis.com/T4QMspbfLg3qTGWY/arcgis/rest/services/WFIGS_Daily_Perimeters_Public/FeatureServer/0).
- [Current perimeters](https://services3.arcgis.com/T4QMspbfLg3qTGWY/arcgis/rest/services/WFIGS_Interagency_Perimeters_Current/FeatureServer/0).

The pilot selects fire incidents (`FI`) with AZ/NM point-of-origin attribution,
including wildfire (`WF`) and prescribed fire (`RX`). Complex parent records
are excluded. Invalid/quarantined archive incident/perimeter records are
excluded where those flags are available; the current and daily services use
their published filtered views. This is not a census of every ignition, nor a
spatial intersection inventory of fires spreading into AZ/NM from other states.

The current case shows what the current service returns, not a separately
verified list of actively burning fires. Record age and containment can vary.
The two historical cases select new discoveries and earlier incidents with
reported out dates within or after the selected period. Start is inclusive and
end exclusive, using UTC dates. They show latest returned archived
attributes and the latest available matched footprint, even if its capture
date is after the discovery window. They do not reconstruct daily acreage,
containment, status or fire growth. No historical date slider is exposed.

November 29 symbol refinement: point radii now use five reported-acreage
classes: under 10, 10–99, 100–999, 1,000–9,999 and 10,000+ acres. These are
discrete size classes, not proportional acreage circles. Unknown acreage has a
separate legend entry and is never converted to zero. Selection adds a small
outline/radius emphasis while preserving the original size class. Fire type
retains its wildfire/prescribed color.

Recorded status is evaluated at the exclusive historical period endpoint or
the current source-retrieval timestamp (including that timestamp). It uses the
reported fire-out date, not containment: faded fill means out before the end;
a dark solid rim means an out date at/after the end; dotted rims indicate
unknown out dates or acreage. Invalid/missing discovery times, out dates before
discovery and future current-snapshot out dates are flagged for date review.
Hover details, the table, CSV and the map-bounds summary expose
the same categories. The source date and endpoint are visible in incident
details. These categories describe recorded dates and do not confirm flames
or reconstruct physical burning throughout the selected interval.

The right panel now has period-linked, single-selection activity buttons:

- **Newly reported (discovery):** discovery falls within the period. This is
  not a claim about the date of a bulletin or the first database submission.
- **Ongoing at end (dated):** discovered before the endpoint and an out date
  is recorded at/after it. This reconstructs a recorded incident interval,
  not confirmed flames or a historical containment percentage.
- **Out during period:** the out date falls inside the period.
- **Status unknown:** no usable out date; never assumed ongoing.
- **Check recorded dates:** contradictory/missing dates; no inferred activity.
- **All available fires:** reset only the activity selection.

Categories overlap: a new fire may also be out during the same period. Counts
use map bounds plus other filters and ignore the selected activity category so
users can switch categories without losing context. The selected category
filters the full matching map/table/CSV, not only the points in view. Period
changes preserve the selected category and recalculate it against the new
window. Current uses the seven UTC calendar dates through the retrieved snapshot
timestamp; older unknown-status records returned by that current service remain
explicitly unknown. Future discoveries and known out-before-start incidents
are excluded from period filtering, protecting later shared-date integration.

Documented carry-in fires are now included: 61 in May–August and 37 in January.
Older records without an out date remain a coverage gap: the regional source
has 3,480 before May and 3,360 before January. Only their counts are retrieved;
they are not all downloaded or counted as ongoing. Complete physical-burning
history remains unsupported. The standard Explorer's shared controls have not
yet been modified; the pilot period selector exercises the same interval logic.

Stable IRWIN identities join point and polygon records; names are not join keys.
Some dated perimeter history exists, but continuity is not guaranteed. All dated
records are assessed, while the browser receives only one selected footprint
per incident. Capture and edit timestamps remain distinct. A separate future
assessment is required before historical as-of selection or growth animation.

Reported incident size and mapped polygon acreage are separate. Neither means
burn severity. Missing values remain unavailable and zero remains zero.
Do not sum component and complex areas or infer daily growth from revisions.

## Observed coverage

The November 29 assessment returned these valid source records by discovery
year; this tests availability for 2024–2026, not the full historical extent or
completeness relative to an independent fire census:

| Year | Incident records | Interagency perimeter records |
| --- | ---: | ---: |
| 2024 | 3,469 | 412 |
| 2025 | 2,899 | 261 |
| 2026 to assessment date | 3,496 | 258 |

| Pilot window | Unique incidents | Wildfire / prescribed | Matched footprints | Dated daily records / all daily records | Incidents with multiple distinct dated footprints |
| --- | ---: | ---: | ---: | ---: | ---: |
| Current service snapshot | 6 | 1 / 5 | 0 | 0 / 0 | 0 |
| May–August 2025, including documented carry-in | 1,562 | 1,528 / 34 | 179 | 615 / 733 | 51 |
| January 2025, including documented carry-in | 240 | 158 / 82 | 22 | 23 / 25 | 1 |

The six current records therefore need point-only display. A missing matched
perimeter is a source-coverage state, not an empty or zero-area fire.

## Workload and guardrails

Initial discovery-only build: **27 requests, 8,583,880 downloaded bytes,
38.29 seconds**. The carry-in refinement reused those caches and downloaded
**94,818 additional bytes in 14 requests**, taking 24.81 s including processing.
All three expanded cases plus assets and reports occupy approximately **1.50 MB**
in the viewer. Expanded full offline replay used **zero requests** and about
**18 s**. Original discovery-only replay took about 16 s.
The separate current-only live query/normalization benchmark used **3 requests,
6,189 bytes and 0.97 s**, returning six incidents and no polygons. This is a
quiet-day laptop result, not production overhead or a busy-season guarantee.
The live current-only benchmark does not redownload historical comparisons.

Requests use regional filters, selected attributes, deterministic pagination,
count/duplicate checks, 60-second per-request timeouts and a 60-request cap per
context. Cache records retain response SHA-256, exact request URL and retrieval
time. Cache-only replay rejects missing/modified files. Failed builds retain
downloaded pages for resume and do not replace the last complete viewer.

Display polygons use a server tolerance of 0.0005 degrees, then a local 100 m
topology-preserving simplification. GDAL uses Esri ring orientation to associate
holes with shells; it does not promote holes to filled polygons. Raw downloaded
responses remain in the local source cache. These are display footprints, not
incident operations geometry.

The viewer loads the selected case only, caches it in the browser, loads its
geometry separately and renders 50 table rows at a time. Generation guards
discard late responses after period changes. Only map tiles use external
requests in the browser; fire data are served locally. Asset checksums and
source/date/identity/zero-value tests protect the local release.

## Build, validate and preview in R

From the project root:

```r
options(swc.wildfire.download = TRUE, swc.wildfire.refresh = FALSE)
source("scripts/assess-wildfire-sources.R")
source("scripts/build-wildfire-pilot.R")
source("scripts/test-wildfire-pilot.R")
source("scripts/preview-wildfire-pilot.R")
```

Preview: <http://127.0.0.1:8809/>. No Quarto render or site-wide rebuild is needed.
Select the busy 2025 period for a useful perimeter comparison; Wildfire is the
default type, with prescribed fires separately selectable. Click a point,
polygon or table row for the same pinned incident; map selection brings its
table page into view. The side panel follows map bounds and filters, and its
All types button resets only the fire-type filter. CSV exports use all matching
rows, not just the visible table page.

The test script discovers Node using the existing project helper. If needed,
set `options(swc.streamflow.node = "C:/path/to/node.exe")` to a real executable
and rerun. It does not silently report JavaScript checks as passed without Node.

Workload comparison:

```r
options(swc.wildfire.download = TRUE, swc.wildfire.refresh = FALSE)
source("scripts/benchmark-wildfire-pilot.R")
root <- "data/diagnostics/wildfire-pilot"
read.csv(file.path(root, "benchmark-history.csv"))
read.csv(file.path(root, "incremental-benchmark.csv"))
```

Refresh the viewer from the newly benchmarked caches without more requests:

```r
options(swc.wildfire.download = FALSE, swc.wildfire.refresh = FALSE)
source("scripts/build-wildfire-pilot.R")
source("scripts/test-wildfire-pilot.R")
source("scripts/preview-wildfire-pilot.R")
```

Set `swc.wildfire.refresh = TRUE` only to deliberately redownload all pilot
queries, including the historical comparisons; reset it afterward. Rebuild and
reload the browser after asset edits. Keep the preview in the same R session;
stop it with the daemon number printed by `servr`, or restart R.

Review files are under `data/diagnostics/wildfire-pilot/viewer`: source inventory,
discovery-year counts, case coverage, excluded records, requests and build
summary. Benchmark history and the incremental report are in the parent folder.
Source caches are under `data/raw/wildfire-pilot`.

## Follow-ups

After user review, scope busy-season current-refresh
costs, cache retirement and the standard Explorer interface before any staging
or daily integration. Smaller-watershed gauges and Historic Years links remain
the next agreed workstreams afterward.
