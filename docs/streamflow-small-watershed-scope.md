# Smaller-watershed Streamflow: proposed local assessment

This original scope is retained as development history. The local assessment
and three keyed workload trials have since passed, and all ten eligible
candidates are selected for an isolated staging review. See the
[review and staging guide](streamflow-expansion-staging.md) for current status.

Scoped November 30, 2026, after wildfire production acceptance. This document
records a proposal, not approval to add sites to the operational roster. The
existing 32 gauges, daily workflow and published pages remain unchanged.

## Purpose and scale

Add geographically useful tributary context alongside the existing mainstems:
monsoon response, headwater snowmelt, seasonal low flow and selected watersheds
where storm reports/wildfire context can be explored together. An upstream
incident is not evidence that a fire caused a flow response.

Screen 12 candidates first, then propose 6-10 additions based on the evidence.
Prefer catchments roughly 10-250 square miles; allow larger tributaries where
there is a clear geographic/interpretive benefit. This is a selection preference,
not an eligibility rule. Avoid adding numerous nearby gauges that convey the
same signal. Rillito at Dodge is a potential urban-impact reserve, rather than
an initial small-catchment pick: USGS lists 871 square miles.

## Candidate screen

USGS station identity was checked against the official pages below. Current API
freshness, primary daily discharge series, historical eligibility and NOAA
matching have NOT yet been tested. Search-page snapshots do not establish
present operational status. None of these IDs is in the current 32-site source
roster.

| State | Candidate | USGS ID | Proposed assessment role |
| --- | --- | --- | --- |
| AZ | [Sabino Creek near Tucson](https://waterdata.usgs.gov/monitoring-location/USGS-09484000/) | 09484000 | Small mountain watershed and seasonal/monsoon response |
| AZ | [Rincon Creek near Tucson](https://waterdata.usgs.gov/monitoring-location/USGS-09485000/) | 09485000 | Intermittent foothill drainage; compare added value with Sabino |
| AZ | [Wet Beaver Creek near Rimrock](https://waterdata.usgs.gov/monitoring-location/USGS-09505200/) | 09505200 | Verde tributary, seasonal/baseflow and storm context |
| AZ | [East Verde River near Childs](https://waterdata.usgs.gov/monitoring-location/USGS-09507980/) | 09507980 | Mogollon Rim tributary; review transfers and diversions |
| AZ | [Aravaipa Creek near Mammoth](https://waterdata.usgs.gov/monitoring-location/USGS-09473000/) | 09473000 | Larger tributary exception for southeastern AZ coverage |
| AZ | [Chevelon Creek near Winslow](https://waterdata.usgs.gov/monitoring-location/USGS-09398000/) | 09398000 | Larger tributary exception for Little Colorado coverage; fresh-data status requires checking |
| NM | [Rio Hondo near Valdez](https://waterdata.usgs.gov/nm/nwis/uv/?site_no=08267500) | 08267500 | Northern mountain headwater and snowmelt context |
| NM | [Tesuque Creek above diversions near Santa Fe](https://waterdata.usgs.gov/monitoring-location/USGS-08302500/) | 08302500 | Small Sangre de Cristo watershed; verify station/series continuity |
| NM | [Rio Nambe above Nambe Falls Dam](https://waterdata.usgs.gov/monitoring-location/USGS-08294195/) | 08294195 | Headwater comparison above named reservoir; confirm other management influences |
| NM | [Rio Mora near Terrero](https://waterdata.usgs.gov/monitoring-location/USGS-08377900/) | 08377900 | Upper Pecos headwater and seasonal response |
| NM | [Rio Ruidoso at Hollywood](https://waterdata.usgs.gov/monitoring-location/USGS-08387000/) | 08387000 | Southern mountain watershed and local impact context |
| NM | [Mogollon Creek near Cliff](https://waterdata.usgs.gov/monitoring-location/USGS-09430600/) | 09430600 | Southwestern NM/Gila tributary; verify fresh discharge availability |

The official pages illustrate a wide scale range: Sabino 35.5 mi2 (statistics
page), Rincon 44.8, Wet Beaver 111, East Verde 331, Aravaipa 537, Chevelon 785,
Rio Hondo 36.2, Rio Nambe 25, Rio Ruidoso 120 and Mogollon 69. Re-read API
metadata during the assessment rather than hard-coding these drainage areas.
The [Sabino statistics page](https://waterdata.usgs.gov/monitoring-location/USGS-09484000/statistics/)
provides its published drainage area.

A familiar station name alone is insufficient: the legacy
[Sonoita Creek near Patagonia station](https://waterdata.usgs.gov/monitoring-location/USGS-09481500/)
lists daily discharge through 1972. Do not add it as a current gauge without a
verified active successor. Similarly, a displayed primary stage series or an
empty statistics page does not establish availability of the matching daily
mean discharge series through the APIs used by this project.

## Eligibility and interpretation

Reuse the accepted network's location/state, unique current primary daily-mean
series and revision-window checks. Record drainage area, reference sample
support, continuity, recent numeric daily observations, missing days, qualifiers,
seasonality and regulation/diversion notes. Existing percentile eligibility is
at least 330 supported calendar days and at least 30 approved samples for the
latest observation's calendar day; it does not mean 30 complete water years.

Classify each candidate as historical-context eligible, observations-only,
stale/unavailable, ambiguous series, or excluded/redundant. Preserve zero flows
and percentile ties; never fill missing days or assign artificial precision to
zero-heavy distributions. Review seasonal availability before treating a gauge
as a useful year-round addition. Recent wildfire exposure can affect interpretation
of the historical record; any such claim needs a separately verified source.

Check NOAA inventory matching, stage/discharge thresholds and impact statements
separately. Missing NOAA context does not make otherwise valid USGS observations
unusable. Retain dated flood snapshots and hide current NOAA observations for
past selections as the existing viewer does. Historical high-flow percentiles
are not flood stages or impact thresholds.

This increment remains daily-mean context with the existing 90-day observation
window. Short flash-flood peaks can be obscured by daily averaging; continuous
observations/peaks would require separate timing, caching and UI work.

## Workload and browser acceptance proposal

The accepted November 30 production baseline was 32 requests and 9.3 seconds
for Streamflow. Earlier laptop live incremental runs transferred about 249 KB
and took 13.6-18.9 seconds. These measurements do not predict new-network latency.

Bootstrap metadata, statistics and initial 90-day histories locally outside the
daily update. Reuse those verified references; daily updates should request only
the existing 14-day revision overlap (or the gap after an outage). At the current
one-request-per-gauge pattern, eight additions imply about eight extra daily
observation requests, subject to pagination; request batching is an opportunity
to assess, not an assumed implemented feature.

Proposed acceptance: three complete live incremental trials, with no new
reference/bootstrap requests in the daily path; no more than 15 seconds added
relative to an interleaved same-day 32-gauge baseline; keep total Streamflow
runtime under the existing 60-second target and existing 60-request ceiling.
Report timeouts, retries, bytes, changed dates, gauge failures and source time
budget usage; cache replay is not a live performance benchmark. If the network
does not pass, reduce the selected additions before widening operational budgets.

Measure payload growth, first open, selection/filter response and narrow screens.
An optional Regional / Smaller watersheds / All gauge-group filter is a UI
proposal. Map/table/hydrograph counts, CSV contents and any timeline high-flow
counts must use clearly identified populations and actual eligible denominators.
No additional top-of-page selector is proposed. Preserve shared dates/regions,
independent 90-day flow selection and no future-data leakage.

## Local pilot boundaries and next decision

The current implementation hard-codes 32 in several builders, validators and
transfer tools. Make the pilot roster-aware in isolation; do not append gauges
to production's list while leaving 32-site checks or denominators unchanged.
Keep the accepted roster as the control and all new caches/results in separate
pilot locations. No new historical Explorer backfill or added daily schedule
is implied.

Deliver an eligibility table with source IDs and reasons, mapped geographic
coverage, management/NOAA notes, live workload comparisons and a local preview.
Then choose the final additions before staging. The deferred gray-space fix
beneath wildfire/hazards should accompany the next UI update. Historic Years
links into the existing Daily Explorer remain the agreed follow-up afterward.
