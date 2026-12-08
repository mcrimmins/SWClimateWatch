# Streamflow flood-context pilot

Status: local review only, November 28, 2026. The accepted staging Streamflow
release, standard Daily Explorer, daily runner and production are unchanged.

Follow-up: the accepted presentation is now integrated locally into the standard
Explorer and bounded daily workflow. The combined VM staging trial is pending;
use [the daily/staging guide](streamflow-flood-daily.md) for the new commands and
small NOAA seed package. The standalone pilot remains available for comparison.

## Agreed release scope and Explorer grouping

November 28 user review accepted the local flood-context presentation. Keep the
existing 32-gauge network as the first combined staging/production release set;
additional gauges, sources and forecasts require a separate increment. The
accepted set includes 30 gauges with supported historical percentile context
and two observations-only gauges. NOAA context is attached only where verified:
29 matched locations, 22 with usable thresholds and 18 with impact descriptions.
No NOAA match is substituted for the three missing records.

For actual Daily Explorer integration, everything belongs inside **one outer,
collapsed-by-default Streamflow and flood context section**: the gauge map,
selection controls, hydrograph, linked daily statistics, gauge table, flood
thresholds/impact details, availability table and source notes. The existing
`streamflow-panel` already wraps the complete Streamflow iframe; retain that
single parent boundary when replacing its contents with the combined viewer.
Do not create a separate top-level flood panel or leave coverage information
outside the Streamflow section. Nested flood details, gauge table and flood
availability stay collapsed by default. The Explorer jump button opens this one
outer section. Closing it must hide all streamflow and flood content together.

Before promotion: integrate the accepted flood pilot into that standard
container, verify selected-date behavior so current NOAA snapshots never appear
as historical observations, test bounded reference/status refreshes, then run
the combined staging daily/publication checks. Streamflow/navigation alone have
passed staging; the combined flood-context integration has not yet been staged
or approved for production.

## Availability and workload

The 32-gauge USGS network was checked against the official NOAA NWPS gauge API.
Matches require the exact eight-digit USGS identifier, matching state, valid
NOAA location identifier and coordinates within 5 km. No nearby-gauge substitution
or name-only matching is allowed. All accepted matches were within 0.8 km.

| Check | November 28 result |
|---|---|
| Configured USGS gauges | 32 |
| Verified NOAA matches | 29 |
| Locations with usable flood thresholds | 22 |
| Locations with published impact descriptions | 18 |
| Usable dated NOAA observation snapshots at assessment | 28 |
| Failed requests | 0 |
| Initial reference download | 32 requests; 412,210 response bytes; 14.18 seconds |
| Offline reference replay | 0 requests; 0.97 seconds |
| One regional inventory benchmark | 1 request; 284,184 response bytes; 3.70 seconds; all 29 matched locations present |
| Complete local viewer, including existing USGS charts | About 3.2 MB uncompressed |

NOAA returned no record for Black River near Fort Apache (09490500), White River
near Fort Apache (09494000), and Rio Chama near La Puente (08284100). This can mean
absent or out-of-service NOAA coverage; their USGS daily hydrographs remain
available. A missing record is not evidence of no flood risk. Seven matched
locations lack usable category thresholds, and some threshold locations have no
published impact descriptions. These differences stay explicit in the table.

The regional inventory is a workload/coverage benchmark only: it does not
overwrite the reference assessment or the viewer's observation snapshot. It
demonstrates a possible future daily strategy: refresh status with one regional
request and refresh the slower-changing threshold/impact references separately.
There is no automatic job or staging flag for flood context in this pilot.

## Meaning and safeguards

- Existing USGS charts show daily mean **discharge in cfs**, through their dated
  cutoff. NOAA observed **stage in feet** and instantaneous discharge have their
  own UTC timestamps. No stage threshold is drawn on a daily-discharge axis.
- Stage thresholds are local to the matched gauge. No rating-curve conversion,
  elevation/depth conversion, daily-mean flood classification or historical
  threshold reconstruction is attempted.
- The compact threshold table shows action/minor/moderate/major levels where
  supplied. Sentinel values become unavailable, never zero. Real zero values
  and negative stage remain valid; negative discharge is rejected. Unknown units
  and non-monotonic threshold series are withheld. kcfs is converted to cfs.
- A threshold comparison uses only a matched, in-service, fresh NOAA **observed**
  snapshot with compatible units and a published minor threshold. Missing levels
  do not imply no flooding. Labels identify the highest supplied threshold
  reached rather than asserting a complete observed flood-severity classification.
  Forecast status is never used. Observations older than 24 hours, future-dated
  by more than 10 minutes or paired with stale reference data are not assessed.
- Impact descriptions are NOAA's **potential impacts at published levels**, not
  evidence that an impact occurred. They are rendered as text, not HTML. The
  prominent NOAA gauge link provides access to current official information.
- Map colors remain the existing historical daily-flow percentile categories.
  NOAA references apply to the current reference snapshot, not to historical
  Explorer dates. Archives are outside this pilot's scope.

## Build, validate and preview in R

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")

# Uses the existing 32-gauge/90-day USGS snapshot. No USGS download or rebuild.
options(swc.flood.download = TRUE, swc.flood.refresh = FALSE)
source("scripts/assess-streamflow-flood-context.R")
source("scripts/build-streamflow-flood-context.R")
source("scripts/test-streamflow-flood-context.R")
source("scripts/preview-streamflow-flood-context.R")
```

Preview: <http://127.0.0.1:8812/>. The initial selection is a matched gauge with
both thresholds and impacts (Salt River near Roosevelt). Selecting a map marker,
USGS gauge row or flood-availability row updates the shared gauge selection.
The existing 7-/30-/90-day hydrograph controls and linked daily statistics remain.

November 28 layout revision: the **Flood thresholds and potential impacts**
section sits below the hydrograph and is collapsed by default. The chart's
**Flood references** button previews the threshold table on hover or keyboard
focus; clicking opens the full section below. Where NOAA supplies usable cfs
thresholds, **Show discharge reference lines** optionally adds dashed lines and
expands the flow scale to include them. Equal levels share one line. Stage-only,
out-of-service or stale references are never projected onto the discharge axis.
These are current reference levels alongside daily means, not historical flood
classifications or instantaneous flood peaks. The overlays are off by default.

The network-wide **Flood-context availability across the network** table is
also collapsed by default. It remains available as a coverage reference, with
linked gauge selection and assessment/workload downloads, for eventual site
integration. It is not a prominent additional table in the main reading flow.

The first assessment allows up to 32 requests within a 120-second source budget,
with a 15-second per-request limit. Verified cache entries are reused and failed
builds can be resumed. Public raw cache: `data/raw/nwps-flood-context`.
Source checksum markers include endpoint, HTTP status and download time. A failed
refresh retains verified data with an explicit stale-reference flag; an
unverified cache cannot supply data. A source-confirmed 404 is cached separately
from a failed request. Reference-cache freshness is seven days; it does not
extend the 24-hour observation rule. Repeat with `swc.flood.refresh = TRUE` when
you want a fresh NOAA detail snapshot for every gauge.

Optional single-request live workload benchmark:

```r
options(swc.flood.download = TRUE, swc.flood.inventory.refresh = TRUE)
source("scripts/benchmark-streamflow-flood-context.R")
```

Offline replay, without any source requests:

```r
options(swc.flood.download = FALSE, swc.flood.refresh = FALSE)
source("scripts/assess-streamflow-flood-context.R")
source("scripts/build-streamflow-flood-context.R")
source("scripts/test-streamflow-flood-context.R")
```

Reports under `data/diagnostics/streamflow-flood-context`:

- `availability.csv`: all 32 matches, threshold/impact counts and source notes.
- `requests.csv`: reference-cache reuse, freshness and request outcomes.
- `benchmark-history.csv`: initial/reference replay measurements.
- `inventory-workload.csv` and `inventory-assessment.csv`: optional batched-status
  benchmark and matching evidence.
- `viewer/flood-release.json`: checksums covering the complete local release.

## Official sources

- [NOAA NWPS API description](https://water.noaa.gov/about/api)
- [NOAA NWPS API schema](https://api.water.noaa.gov/nwps/v1/docs/)
- [Example gauge: Salt River near Roosevelt](https://water.noaa.gov/gauges/slra3)

The NWPS application API supplies current observations, forecasts, flood levels,
impact statements and gauge metadata; its documented historical coverage is
limited to crests and low-water history. This pilot does not backfill NOAA
observations or carry current thresholds backward into the Explorer archives.
