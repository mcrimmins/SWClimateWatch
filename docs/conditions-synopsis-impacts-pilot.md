# Synopsis extremes and impacts: local evidence pilot

This standalone review uses cached Daily Explorer report/hazard releases,
expanded42 hydrographs and archived wildfire records. It does not change the
existing synopsis, site files, daily settings, source caches or publication.
No source downloads, API calls, AI generation or map rebuilds are performed.

Run from the project root in RStudio:

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/test-synopsis-impacts-pilot.R")
source("scripts/build-synopsis-impacts-pilot.R")
source("scripts/validate-synopsis-impacts-pilot.R")
source("scripts/preview-synopsis-impacts-pilot.R")

root <- "data/diagnostics/synopsis-impacts-pilot"
read.csv(file.path(root, "build-summary.csv"))
read.csv(file.path(root, "case-summary.csv"))
```

The static preview opens `index.html` directly; no preview server is required.
The default local inputs are the September 2026 WY2026 archive viewer, January
2025 WY2025 viewer, expanded42 Streamflow viewer and the connected Wildfire
pilot. Missing files stop the build rather than trigger a download. Source
paths are explicit in `impact_synopsis_sources()` and the output evidence.

Default examples select a complete active seven-day storm-report window in the
cached September release and a nonoverlapping lower-report winter comparison.
“Quiet” describes relative storm-report activity, not all hazards, fire activity
or hydrological conditions. The observed defaults are endpoints September 30,
2026 and January 3, 2025. The latter includes late-December dates. Streamflow
outside its rolling observation cache is explicitly unavailable.

At most three highlights are selected deterministically: an attributed impact
report, supported endpoint high/low-flow context, newly discovered wildfire
counts, then compatible-unit report maxima if slots remain. All other
candidates remain in expandable evidence tables. These are review priorities,
not a validated severity score. NWS hazard counts remain separate context;
warnings and potential impacts are not observations of damage. Qualifying
impact reports are shown as source statements; they are not independently
verified or inferred from hazard polygons. Rainfall reports may have different
accumulation durations. No historical-record claim is made from report maxima.

Reports/hazards use half-open noon UTC windows matching precipitation-map
timing. USGS daily-mean observations retain their calendar dates and comparison
support; the highlighted flow counts refer to the endpoint, not a seven-day
mean or instantaneous peak. Coverage also records eligible gauge-days. Zero
flow is retained. Stage-based flood thresholds are not compared with discharge,
and current NOAA context is not reconstructed for historical dates.

Fire counts use recorded discovery times, exclude prescribed fires and invalid
discovery/out chronology, and deduplicate incident IDs. Archived records may
include later updates; displayed acreage is latest reported incident acreage,
not area burned during the period. Missing out dates do not establish that a
fire is currently burning. No daily growth or overall ongoing-fire claim is
generated. External Explorer links open the supported archive year; the user
selects the matching date. No unsupported date/incident deep links are invented.

`evidence.json` retains selected and unselected evidence, source directories,
periods, support and snapshot dates. `input-checksums.csv` hashes every consumed
input. Validation checks input/output hashes, replays facts and selection from
the original cached files, and checks regenerated HTML. A source revision
requires rebuilding the pilot; an old validation result does not certify new
inputs. Build measurements are local elapsed time/bytes and zero requests,
not estimates of future daily publication costs.

Optional custom review cases (using the main September source):

```r
options(swc.synopsis.impacts.cases = data.frame(
  label = c("Selected active window", "Selected comparison"),
  date = c("2026-09-30", "2026-09-09"), days = c(7L, 7L)
))
source("scripts/build-synopsis-impacts-pilot.R")
source("scripts/validate-synopsis-impacts-pilot.R")
source("scripts/preview-synopsis-impacts-pilot.R")
options(swc.synopsis.impacts.cases = NULL)
```

Review wording, selected versus omitted candidates, attribution, source-specific
dates and quiet/partial examples before deciding how this should join the
existing synopsis. Staging integration and automatic updates are not enabled.
