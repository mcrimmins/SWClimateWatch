# Daily Explorer wildfire integration — local review

November 29, 2026. This review overlays the accepted connected Explorer and
Streamflow/flood review without changing operational site files, publishing,
copying either archive, or enabling daily wildfire updates.

## Build, validate and preview

Run from the project root in R:

```r
options(swc.wildfire.download = TRUE,
        swc.wildfire.rebuild_inputs = FALSE)
source("scripts/build-daily-explorer-wildfire.R")
source("scripts/test-daily-explorer-wildfire.R")
source("scripts/preview-daily-explorer-wildfire.R")
```

Open <http://127.0.0.1:8810/>. The build reuses verified wildfire inputs by
default; missing public inputs may download. Set `swc.wildfire.download = FALSE`
for cache-only operation. Set `swc.wildfire.rebuild_inputs = TRUE` to regenerate
the derived wildfire bundles using available raw caches. Restore FALSE afterward.
The validation script requires Node and checks existing archive metadata, so
it can take longer than a cached UI rebuild. Output and summaries are under
`data/diagnostics/daily-explorer-wildfire`.

The laptop's accepted current Explorer cache ends October 5, 2026; that is not
the VM's current production date. Both complete archive years remain available:
735 selectable dates across WY2025, WY2026 and the retained current window.

## Shared controls and deliberate differences

| Control | Behavior |
| --- | --- |
| Date and archive month/year | One authoritative date for all sections; no replacement date when data are missing. |
| Summary window | Existing map-view and report-window controls synchronize one, seven or 30 days, trailing through the selected endpoint. No extra timeline selector. |
| Region | AZ/NM, Arizona or New Mexico propagates to wildfire and Streamflow as well as existing regional controls. |
| Report timing | Precipitation-map windows end at 12 UTC on the selected date; UTC windows end at 00 UTC the following date. Reports, hazards and wildfire share these endpoints. |
| Multiday map thumbnails | Seven-day grids show three days on either side. Thirty-day grids show 14 before and 15 after the selected date. These display grids differ from trailing summary intervals. Unavailable dates stay unavailable. |
| Weather averaging | Daily, seven- and 30-day weather means remain a separate map-product choice. |
| Streamflow hydrograph | Defaults to seven days when map view is a single day; retains explicit one-/90-day options. Earlier archives outside the flow cache show unavailable. |
| Wildfire filters | Type, acreage, search, activity and selected incident persist across date/month changes where applicable. |

Wildfire events use one collapsed section with a jump button, linked map,
table, details and existing source/coverage explanations. Incident data load
only after opening the section. The activity summary uses compact monthly
counts and does not preload every month's incident geometry.

## Regional activity context

The original compact weather header, report row and hazard row remain. Two
small color-coded rows below the hazard row show **Fires** (new wildfire
discoveries) and **High flow** (gauges above the historical 90th percentile).
Both are daily values even when the selected product window spans 7/30 days.
No additional activity selector or large selected-period text box is shown.
Hover or keyboard-focus a day for new/dated ongoing/reported-out/unknown-out
fire counts and both high/low flow counts with the eligible-gauge denominator.
Wildfire period summaries remain in the wildfire section itself.

Fire counts describe reported activity, not a climatological anomaly. Low/high
flow compares available observations with each eligible gauge's calendar-day
historical statistics. Unsupported or missing observations are unavailable,
never zero. Wildfire activity categories overlap and exclude prescribed fires
from the top wildfire counts; the detailed viewer retains prescribed-fire filters.

## Interpretation and workload

Discovery and recorded out dates define incident membership. Known dated
carry-ins are included. Older incidents with no out date are not assumed to
remain ongoing when crossing months or water years. Newly discovered incidents
with unknown out dates remain visible and explicitly uncertain. Ongoing means
supported by recorded dates, not confirmation that flames were present.
Containment does not substitute for an out date. Acreage and optional footprints
are latest archived records, not reconstructed daily size or geometry.

Initial coverage preparation used 43 new requests, 14.71 MB and 96.61 seconds;
54 total requests included 11 cache hits. The three source bundles contain
7,206 incident records before cross-bundle deduplication; their viewer files
total approximately 5.1 MB. This is not the initial browser download size.
The final cached review rebuild took 35.46 seconds with zero source requests
and zero archive copies. Subsequent review builds reuse these inputs. Production daily overhead has not
been established and automatic wildfire updates remain disabled.

Validation covers 3,600 actual-data comparisons between summary counts and
viewer filters across month/year endpoints, both timing choices, three regions
and all summary windows. Existing weather, reports, hazards, Streamflow,
navigation and loading regression suites also pass. Browser review checked
lazy opening, linked counts, region/period changes and UTC endpoint changes.

Review July 2025, the September/October boundary, all three summary windows,
region changes, activity metrics and collapsed-section jump navigation before
preparing a staging release.

November 29 alignment review: row labels follow measured row centers at any
column width, including a five-day current window. The selected day scrolls
toward the center of long timelines, clamped at the available edges. Single-day
mode retains the seasonal range; multiday timelines and map grids share centered
display dates. This does not change event counts or trailing summary endpoints.

Product disclosure headings now share a single type size, weight, spacing and
secondary metadata style across Streamflow, wildfire, storm reports, hazards,
weather maps and forecast discussions. Regional sections show the selected
date and summary region; weather/discussion headings identify UTC. Narrow
screens wrap secondary context below the title. Source dates and coverage
limitations remain inside each product section.
