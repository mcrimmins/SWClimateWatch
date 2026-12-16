# Development roadmap

Planning review: December 14, 2026. This is the consolidated backlog, not a
commitment to enable every candidate product. No production settings change
when this document is edited.

## Collaboration and scope guardrails

Agreed November 6, 2026: use this document as the shared project roadmap and
the continuing roadmap conversation for new ideas, scoping and prioritization.
Update this roadmap only with decisions explicitly agreed with the user.
Monthly PRISM development is underway in a separate conversation; do not modify
its implementation files as part of roadmap planning.

## Operational baseline

December 14 Home impact-summary closeout: the user confirmed production after
staging acceptance and the next scheduled daily check returned **PUBLISHED** on
**2026-12-14**, with data through **2026-12-13**. The trailing 30-day summary
contained **358 storm reports and 22 wildfire discoveries**, built in **3.197
seconds with zero additional source requests**; publication was recorded at
**2026-12-14T15:59:48Z**. Home thumbnail, full PNG, counts, matching climate cutoff
and source/rendered assets passed. Synopsis was READY with six saved editions;
all 42 gauges, dated NOAA flood context, wildfire and both retained Explorer
archive years passed. The Home graphic and automatic daily updates are
**complete, including scheduled-run verification**. Continue ordinary source
freshness/retry monitoring; no special acceptance run remains outstanding.
See [Home workflow and safeguards](home-impact-daily.md).

December 12 synopsis production closeout: the user confirmed the promoted
impact highlights, seven-day publication history, date formatting and automatic
daily updates in production. The scheduled-run check returned **PUBLISHED** on
**2026-12-12**, with data through **2026-12-11**, **four saved daily editions**,
**READY** impact coverage and **zero additional source requests**. Impact
preparation took **1.374 seconds**; publication was recorded at
**2026-12-12T15:58:25Z**. Source/rendered dated evidence, the seven-day menu and
success-only saved history matched. Four editions is the accumulated history,
not missing acceptance coverage; the menu retains up to seven calendar dates.
This completes synopsis release acceptance and next-scheduled-run verification.
See [workflow and safeguards](conditions-synopsis-impacts-daily.md).

December 7 final maintenance closeout: the next scheduled production run
`20261207T150002Z-2223656` completed **PUBLISHED** in **57m 25s** (3,445.117
seconds), with no recorded workflow error. The success marker advanced and the
accepted commit/configuration remained unchanged. Wildfire completed the full
active-window refresh through December 6: **13 requests, zero pending retries,
44.67 seconds**. This verifies ordinary next-day behavior under the bounded
16-request policy, beyond the December 6 same-day recovery.

All final checks passed: Streamflow READY with **42 gauges/42 requests in
11.27 seconds**; NOAA flood context READY with **35 matches, 26 threshold sites,
20 impact sites**, seven requests/six reference refreshes in 4.58 seconds;
source/rendered Wildfire, shared timeline populations and flood snapshots;
NWS hazards (2,155 events, no stale/deferred/pending windows); storm reports
(98/98 available dates, 1,081 reports, no missing/stale dates); all **62 station
histories/5,948 annual chunks** and December 6 page dates; all six sizing assets;
and all four source/rendered WY2025/WY2026 archive markers (**730 dates**).

The daily-run maintenance release and stability closeout are **complete**. The
efficiency assessment remains closed by user decision; no further runtime
optimization or special acceptance run is selected. Continue ordinary source
freshness/retry and monthly-cycle monitoring. The earlier optional CORe weather
retry remains a routine monitoring item; this verification output does not
establish its latest weather coverage. Earlier dated pending checkpoints below
are development history and are superseded by this acceptance.

December 4 decision: close the update-cycle efficiency assessment and stop
additional runtime optimization. The user judged the preliminary 5–10 minute
potential saving insufficient to justify further complexity; that estimate was
not a measured saving. No new station calculation caches, archive-validation
shortcuts or incremental rendering changes are selected. Preserve the existing
data freshness, request/time budgets, publication gates and archive retention.

Stability evidence for the tested maintenance release: staging commit
`ae08e27ba85ae34c6f8014eed7b797ff62b33a06` includes observational workflow/station
timings, the conditional fingerprint change and bounded stale USGS series
metadata repair. The live Streamflow-only check restored all 42 gauges through
December 3 in 11.81 seconds with 43 requests, including one Tucson metadata
repair, zero failed/stale gauges and no bootstrap/statistics requests. The
subsequent full timed staging cycle recorded **899 complete spans, zero failed
spans** and a **20m 13s publication**; all 62 station measurements passed and the
report bundle was produced. Publication checks include source/rendered rosters,
dated flood context, shared timeline populations and both retained archive years.
The runner checks production HEAD/configuration and permanent staging settings
remain unchanged. This is staging acceptance, not production rollout evidence.

December 6 scheduled production verification: the maintenance rollout's next
run passed the publication/success-marker checks and source/rendered expanded42
checks through December 5. Streamflow was READY: 42 requests in 11.65 seconds.
NOAA flood context was READY: 35 matches, 26 threshold sites, 20 impact sites,
seven requests and six reference refreshes in 3.25 seconds. Both archive years
and 730 completed-year dates remained connected. Final acceptance stopped at
the strict Wildfire check: PARTIAL, 12 requests and one pending daily-perimeter
query, whose valid cached response was a day old. Subsequent step-3 checks did
not run, so release closeout was pending at that checkpoint. The December 7
scheduled-run verification above subsequently completed it.

The read-only request audit confirmed 13 active-window queries: twelve fetched
and one reused because of the 12-request cap. A local correctness repair raises
the bounded allowance to 16, shares it with the checker, and lets retry mode
refresh other stale inputs within spare capacity while reserving queued-query
capacity. Regression coverage includes the old 12-request failure, recovery from
an old queue, another next-day refresh, offline reuse, hard budget exhaustion and
strict READY/date/zero-pending checks. Staging acceptance passed December 6 at
`8669501`: a full daily cycle published and exited 0; Wildfire was READY through
December 5 with 13 requests, zero pending retries and 41.83 seconds elapsed.
Source/rendered Wildfire, expanded42/flood, hazards, reports, all 62 station
histories, frame-sizing assets and all four archive markers passed. Production
HEAD/configuration and permanent staging settings were unchanged. The 1h 25m 51s
cycle included 30 changed/processed PRISM dates and rebuilt maps; it is not a
cached-run comparison. One CORe weather date remains explicitly queued for retry
(29/30 recent and 95/96 Explorer dates), with zero wind overlays withheld.
Controlled production rollout passed December 6 at `2e684fd`: the Wildfire-only
refresh completed READY through December 5 with one deferred query fetched,
zero pending retries and 40.61 seconds elapsed. Site-only publication completed
in 22m 05s with 54/54 current and 352/352 historic map checks. Source/rendered
Wildfire, expanded42/flood, hazards/reports, all station histories, sizing assets,
all four archive markers and the unchanged production configuration passed.
The existing schedule was not changed. The required next scheduled daily-run
verification passed December 7; acceptance does not rely on same-day cache
reuse. Promotion checkpoint:
`/home/crimmins/.local/state/swclimatewatch/wildfire-budget-production-20261206T132117-2125020`.
Keep this as operational stability work; do not reopen the efficiency project
or promise a runtime saving.
See [assessment closure](update-cycle-assessment.md#december-4-assessment-closed-stability-release-closeout)
and [metadata repair](streamflow-metadata-repair.md).

December 1 production completion: the user reviewed and accepted the expanded
42-gauge Streamflow network, automatic daily updates and Wildfire/NWS hazard
grey-box fixes at `ccb5034ec94b0ec3e140c5d147e2589178d9e8c0`. The full production
workflow published in **39m 31s**, exited 0, and passed all promotion checks.
Streamflow was READY through November 30: **42 gauges, 42 requests, 10.07 s**.
Historical categories were available for 39 gauges on that date; two sites are
observations-only and one lacked a current numeric category. Configured sites
and daily eligible counts must remain distinct. NOAA flood context was READY:
**35 matches, 26 threshold sites, 20 impact sites**, seven requests and six
reference refreshes in 6.36 s. Exact source/rendered rosters, dated snapshots,
timeline populations and shared controls passed. All six event-frame sizing
assets matched source/rendered output, and the user confirmed the production
layout. Both WY2025/WY2026 release markers passed unchanged: **730 archive
dates**. All **54 current and 352 historic** map checks passed. No promotion
remains for the expansion or layout fixes; the original 32-gauge network remains
the benchmark control, while production daily updates use expanded42.
See [42-gauge production procedure](streamflow42-production.md).

Operational follow-ups before/alongside the efficiency review: confirm the next
scheduled run preserves expanded42 and both archives; monitor November Monthly
Climate availability (October remains the verified published release) and the
single November 30 CORe date queued for retry (29/30 recent and 90/91 Explorer
dates available). The first promotion attempt stopped before upload because
November inputs were pending and the checked-out monthly page had no verified
retained release. Cached Monthly Climate reconciliation restored the accepted
release, after which promotion succeeded. Review moving that reconciliation
ahead of the monthly readiness check so a future checkout/month rollover does
not repeat this ordering failure; do not bypass publication validation. Six
empty-range min/max warnings remain to trace to their generating stage. These
follow-ups do not reopen the accepted 42-gauge release.

November 30 wildfire production completion: wildfire events, the standard
Daily Explorer integration and automatic daily updates are complete at
`f9fbe7657817712a965aa8cb83513bb42f44efb7`. The production daily workflow
published in 40m 38s and exited 0. Wildfire was READY through November 29,
using verified caches with zero requests and zero retries pending (40.75 s).
Source/rendered checks passed for the shared controls, reviewed timeline rows
and hover assets, all 26 navigation partitions and both completed archive years
(730 archive dates). All 54 current and 352 historic map checks passed.
The existing daily schedule has the wildfire opt-in enabled; no production
promotion remains. A fresh scheduled incremental source refresh still needs
monitoring: this accepted production run reused staging's verified inputs.
The separate CORe warning covered one missing date already queued for retry.
The gray-space layout follow-up was completed and accepted in production
December 1; see the current completion entry above.

November 29 production confirmation: the user reviewed and accepted Streamflow,
flood context, Explorer section-jump navigation and automatic daily updates on
production. This increment is complete; no staging or production promotion
remains. The reviewed network includes 32 USGS gauges (30 with eligible
historical statistics and two observations-only sites), a rolling 90-day
observation window, and NOAA context for 29 matched locations, including 22
with thresholds and 18 with impact descriptions. All Streamflow/flood content
shares one collapsed Explorer section; gauge and availability tables are
collapsed by default. The hydrograph defaults to seven days for a single-day
map selection. Current NOAA snapshots retain their own dates and are hidden
when viewing earlier dates. WY2025 and WY2026 remain part of the connected
Explorer. See [production guide](streamflow-production.md).

The accepted November 28 staging NOAA refresh used one request, 284,143 bytes
and 2.93 seconds. These are staging measurements, not production timing.
The November 30 production log now supplies an operational timing baseline:
32 Streamflow requests took 9.3 seconds; NOAA flood context used six requests
and four seconds, with 29 matches, 22 threshold sites and 18 impact sites.
Monitor scheduled freshness, cache reuse and archive retention separately.

November 27 checkpoint: the combined Daily Explorer and both completed-year
archives are published in production. The accepted full staging daily run
retained WY2025 and WY2026; production's subsequent site-only publication
completed in 21m 55s with 54/54 current and 352/352 historic map checks passing.
Both archive releases and connected navigation passed publication validation.
Weather coverage was 29/30 recent dates and 85/86 Explorer dates, with no wind
overlays withheld. The hazard-index sealing and full-screen entry ordering
fixes passed before upload. No archive promotion remains; today's scheduled
production daily run and retention of both archive years still need confirmation.
See [production guide](daily-explorer-connected-production.md).

Cleanup is paused at read-only audit/recovery/preflight preparation; no removal
of audited map images has occurred. Keep recovery archives and operational
release directories. Review the November 27 daily result before retiring the
two completed-year transfer packages. See [cleanup checkpoint](#cleanup-after-archive-acceptance).

November 23 NWS hazards: development, full staging daily acceptance and
production publication are complete at `9d3a19126a95aa88af2459e0de7307d823b717eb`.
The production run published in 29m 46s and exited 0. Hazard refresh was READY:
2,073 events through November 22, two requests/two refreshed/four reused,
no stale/deferred windows or pending retries (85.264 s). Source/rendered checks
passed for 83 Explorer dates and 897 reports across 84 report dates. Weather
coverage was complete; 54 current and 352 historic maps passed validation.
Permanent daily opt-in was part of the promotion procedure; monitor subsequent
scheduled runs separately. The initial two-year Explorer backfill is now also
published, as recorded in the November 27 checkpoint above.

Historical November 18 repository baseline: [PR #1](https://github.com/mcrimmins/SWClimateWatch/pull/1)
merged `codex/daily-explorer` into `main` with merge commit
`e1deb03681f286f7f6a7c7b5eac60a3ddc729ec6`. The laptop and both VM checkouts
were aligned at that point. Subsequent feature releases are recorded below;
this historical baseline does not assert that current checkouts remain pinned
to the merge commit. The merge itself did not publish or change the daily cron.

November 22 current release confirmation: the historical Selected Station
viewer and automatic daily history refresh are complete in production. The
November 21 production workflow and source/rendered checks passed; see the
release evidence below. No staging or production promotion remains for this
increment. Monitor the next scheduled run separately.

November 13 operational review: the station update, monthly manifest and browser
freshness repairs are complete in production. The scheduled daily run succeeded;
see the completion evidence below. Continue routine source/cache monitoring.

November 15 production confirmation: the PRISM comparison code-review fixes
have completed local review, staging, production cache rebuilds and publication.
No further promotion step remains for this increment.

November 17 production confirmation: the user confirmed promotion of Interactive
Maps and automatic refresh at release `1c23270adfe1f17e47ff7f0cb9a4519f20a87f56`,
after a successful full staging daily run and final layout review. No promotion
remains for this feature. Confirm the first subsequent scheduled production
refresh and next automatic monthly rollover separately; no new production
run timing or source-coverage report was supplied today.

November 17 raster plotting completion: the user confirmed staging and production
review of release `d00e5b9794a22cbf4c69222a913f31bccf00a2fe`. Freeze-free season
length and departure PNGs were promoted with the shared native-cell geometry
fix and cached-only rebuild tools. No rendering-fix promotion remains. Monitor
the next scheduled run for plotting warnings; no new production timing or
warning-count log was supplied with this confirmation.

The user confirmed the November 4 morning production run published release
`e4ec458d049417e567ba182eb824d4070b8d4e0e`. Production runs daily on the AWS VM;
the laptop remains the development environment, with a separate VM staging
checkout and S3 prefix for testing releases.

Live features include:

- Native-cell plotting for sparse/missing-axis grids, confirmed in production
  November 17. Freeze-free season length and departure maps were rebuilt from
  cached derived grids. Dense grids retain the raster fast path; numerical
  values, masks and comparison caches are unchanged.

- Interactive Maps, production confirmed November 17: 39 Current Conditions
  choices, seven Daily History views over 30 retained days and 28 Monthly Climate
  choices. Linked selectors, native-cell point tables, basemaps/roads and a
  full-screen view are live. Daily/site-only publication refreshes cached inputs;
  monthly data follow the accepted release and revisions. Matching-cache
  retention and checks before upload protect incomplete refreshes. Guidance is
  collapsed below the map; the redundant monthly shortcut is removed.

- Climate of the Region, confirmed in production November 15: all 39 fixed
  1991–2020 reference maps, topic tabs, seasonal comparisons, cached publication
  checks and stable catalog links. No new daily downloads or climatology rebuilds.
- Configurable Home dashboard with map-matched regional summaries, linked
  condition cards, and a current three-month RONI card with separate CPC status.
- Daily Explorer precipitation/temperature maps, synchronized date/timeline/
  single-day/7-/30-day views, weather grids, and archived forecast-discussion
  links with an embedded reader.
- Daily CORe 500-mb heights, 250-mb jet/flow, and PWAT/sea-level-pressure/
  terrain-screened 850-mb-flow maps. Bounded same-source recovery addresses
  selected broken pressure indexes; coverage and withheld overlays are audited.
- Trailing 7-/30-day versions of all three weather maps, integrated into the
  daily workflow and confirmed in production November 12. Missing CORe dates
  and affected means are automatically retried with persistent bounded queues.
- Station Conditions for 62 records (51 mapped), with linked daily charts,
  temperature normals and daily records, selected-period CSV downloads,
  period extremes/historical standing and freeze nights. Water-year,
  cool-season and monsoon precipitation comparisons include historical bounds,
  year selection and closest progression. Monthly climatology offers 1991-2020
  and full available record distributions with linked tables and coverage.
  The historical viewer and automatic updates are confirmed in production:
  Current conditions / Explore station history tabs, custom dates across the
  available record, lazy annual loading, linked chart tables and daily CSV
  exports. Arbitrary custom-period ranks/anomalies remain outside this release.
- Current Snow observed SWE, absolute departure, supported percent of median,
  and exact seven-day net change. Historic peak SWE and snow-covered-day maps
  are published, including seasonal peak-SWE departure and percent-of-median
  companions for WY2005-WY2025, confirmed in production November 14.
- Home Maps/Synopsis tabs and the standalone template synopsis, including
  seasonal snow storage/change highlights, dated supporting evidence for every
  quantitative selected bullet, and matching maps for selected seven-day
  temperature departures. AI synthesis remains deferred.
- PRISM attempts yesterday's complete maximum/minimum/precipitation set and
  falls back when it cannot validate the complete set.

The November 3 staging update took 55m 10s with changed inputs and catch-up
work. It validated 51/51 current and 352/352 historic maps. Weather had 61/63
Explorer dates and 28/30 recent dates, with two pending dates despite the latest
map reaching November 2; inspect those date-specific gaps rather than assuming
the archive is complete. These are staging measurements, not timings for the
November 4 production run. Record the production cumulative/cache timing when
available. Production changes still require local checks, a committed release,
VM staging review and explicit promotion.

### November 8 release review

The user confirmed successful production publication of monthly integration
release `e78825a46737b7adff7f999032f3ffa9fcc2834c` in the project conversation
**Design PRISM RCC-ACIS downloads**. This release includes the earlier Analytics,
station annual precipitation bars and deterministic template synopsis commits.
The previous production-promotion wait is closed; GA4 Realtime collection still
needs separate confirmation. Regional snow narrative was still a follow-up at
that review; its production completion is recorded below. AI remains deferred.

The reported production run finished successfully in **12m 50s** (runner elapsed
771 seconds). It validated **51/51 current and 352/352 historic maps**, updated
62 station records (51 mapped), and reused all 68 Daily Explorer dates/476 maps.
Weather reached November 7 with **30/30 recent and 68/68 Explorer dates**, zero
pending dates and no withheld/unknown wind overlays. This resolves the previously
reported weather coverage gaps at this snapshot; continue monitoring freshness.

**Monthly Climate is live through October 2026:** temperature rankings,
precipitation rankings and SPI at 1-/3-/6-/12-month durations. The completed cycle
made zero new requests and took about one second in the production daily run.
`SWC_MONTHLY_MAPS=true` enables updates within the existing daily cron, with
days 1–5 availability/revision checks, no further requests after cycle success,
retained verified maps on failure and overdue warnings/manual catch-up after
the window. No second cron is needed. The next automatic cycle targets November
2026 during December 1–5. External Drought and Grazing hotlink exports and link
replacement are not confirmed complete by this production report.

**Navigation/About/SPI-footer patch: now live.** The subsequent production
promotion includes the earlier `7fbd6e4` navigation/grouping, Home cleanup,
About-page/SPI-method documentation and SPI-footer changes. The user confirmed
that the resulting production site looks good on November 9. The original
local SPI display refresh rebuilt four maps, reused eight ranking maps and all
four fits, and made zero source requests. See the
[patch release guide](spi-footer-about-release.md).

### November 9 production synopsis follow-up — complete

The user confirmed successful production publication and review after staging.
This closes the regional snow narrative and supporting-link work:

- Seasonal snow storage and exact seven-day net SWE-change highlights use
  explicit AZ/NM area, reference, coverage and recency guards.
- Every selected quantitative bullet has a dated supporting page; a selected
  seven-day temperature claim has its own matching departure map.
- Seasonal selection, a maximum of three bullets per section, source-specific
  dates, unsupported-claim withholding and success-only comparison snapshots
  remain in place. Fictional cases and review candidates remain unpublished.
- The site-only publisher now reconciles Monthly Climate from verified local
  cached releases before rendering, repairing page/asset mismatches after
  checkout. An already matching release uses the fast checksum-only path.

Local tests and all 31 fictional seasonal review cases passed. A local cached
two-pass staging check passed in 17.03 and 9.52 seconds, with identical supporting
outputs and snow-cache reuse. These are laptop smoke-test timings, not a new
production-run benchmark. The exact final VM commit hash and production elapsed
time were not supplied with this confirmation; do not infer them from local HEAD.
No downloads or AI calls were added for the synopsis increment. Continue routine
monitoring of source freshness, reference support, storage and daily timing.

See [implemented synopsis scope](conditions-synopsis-scope.md#november-9-production-increment-linked-evidence-and-snow-context).

### November 10 stable map links — production promotion confirmed

The user expanded stable image URLs from the two Drought and Grazing products
to **all published map images** for reuse by other projects. The user confirmed
production promotion November 10. The release adds predictable `maps/latest/` endpoints for rolling products and a searchable
HTML/CSV/JSON catalog covering both rolling and dated maps. Current PRISM, snow,
all twelve monthly products, daily PRISM maps, CORe maps, historic-season maps
and selected weekly-temperature support maps are included. Original URLs remain
available. Missing/disabled latest products use notice images; integrity checks
run after normal publication validation and optional weather quarantine. Aliases
reuse existing PNGs, with short requested caching and no new source downloads.
Local tests and staging review passed. The supplied staging HTTP check confirmed
200, image/png and the requested public,max-age=300,must-revalidate response.
Production promotion is user-confirmed; no production header output or full-run
timing was supplied. External dashboard embedding and an Arizona-only export
are not confirmed complete and remain separate follow-ups. See
[stable map link contract and review steps](map-hotlinks.md).

### November 12 station enhancements - production confirmed

The user confirmed that the promoted production Station Conditions page looks
good after staging review. This closes the station enhancement release:

- Linked daily precipitation/temperature dates, compact normal/record tables,
  visible new/tied record indicators and selected-period daily CSV exports.
- Period extremes and historical standing grouped directly below the daily
  charts. One collapsed seasonal comparison group opens both precipitation
  plots; its explanatory note remains separately collapsed inside.
- Monthly climatology in its own collapsed section, defaulting to 1991-2020,
  with a full available cached-record alternative and calendar/water-year order.
- Precipitation medians/IQR boxes and actual min-max whiskers; temperature mean
  high/low lines with IQR and min-max envelopes. Linked month tables include
  summary statistics, tied extreme years, sample counts and eligible spans.
- Cached reference preparation is integrated into the standard daily station
  build. Finished-month, coverage, snapshot/date and publication-asset guards
  remain in place; browser selection/export makes no source requests.

Production completion is user-confirmed November 12. The final release hash,
publication elapsed time and subsequent automatic-run cache statistics were not
supplied with this confirmation; do not infer them from laptop HEAD. Check the
next scheduled run for publication success, cache reuse and timing. Further
station climatology/heat extensions remain separate backlog items below.

### November 13 operational repairs - production verified

The November 13 scheduled production run published successfully in **36m 12s**
(runner elapsed 2,173 seconds; exit 0). It validated **54/54 current and 352/352
historic maps**. These results close the three operational fixes:

- **Station update - complete:** the station module-loading repair is deployed.
  The full daily run reported `Stations: updated; 62 records (51 mapped)`,
  replacing the earlier subscript-out-of-bounds failure and retained-page fallback.
- **Monthly manifest warning - complete:** the missing-release manifest guard
  and cached-release reconciliation are deployed. The full run emitted no monthly
  manifest connection warning; October's completed cycle used no new requests
  and took about one second. This does not test December's new monthly cycle.
- **Browser caching - complete:** staging and production site-only publication
  completed the one-time cache-policy upgrade. Staged/rendered asset checks passed
  for two Explorer and nine Station assets. Production HTTP verification returned
  200 and `Cache-Control: no-cache,max-age=0,must-revalidate`. Content-versioned
  app scripts/styles and future publication headers are automatic; stable map
  hotlinks retain their five-minute policy. Already-open tabs still need a reload.

PRISM reached November 12 (24 changed/processed inputs); snow reached November 13
(one new daily grid). Explorer reused 70 dates and rebuilt three, for 73 dates/
511 maps. Weather retained 72/73 Explorer dates and 29/30 recent dates, latest
November 11, with one failed/pending date queued for automatic retry and no
withheld or unknown wind overlays. Means reached 28 periods/84 maps, with six
built, 22 reused, 32 deferred and zero unavailable (56 seconds). The deferred
mean backlog remains bounded catch-up work, not a completed full-archive build.

Remaining maintenance: monitor the CORe retry/mean queues, address repeated
raster-rendering warnings as a separate geometry-only fix, confirm GA4 Realtime,
and verify the December 1-5 monthly cycle. No additional cron or production
configuration change is required for the three completed repairs. The release
hash and detailed station-reference cache statistics were not provided with
this run; do not infer them from laptop HEAD.

### November 14 historical seasonal snow anomalies - production complete

The user accepted the expanded local archive and VM staging site, then supplied
successful production publication output. The site-only run finished in
**4m 44s**, validating **54/54 current and 352/352 historic PRISM maps**. The
dedicated rendered snow check returned **PASS: 21 years, 84 snow maps, 42 anomaly
companions and zero failures**. Feature delivery and production promotion are
complete; the exact final release hash was not supplied with this confirmation.

Historic Years WY2005-WY2025 now include peak SWE, snow-covered days, peak-SWE
departure from median and peak-SWE percent of median. Comparisons use the
screened WY2005-WY2025 seasonal peaks, at least 18 eligible reference years and
95% daily coverage per eligible year. Percentages require a median peak of at
least 1 inch. Departure gray/white distinctions, unavailable cells, documented
peak masks and existing archive review cautions are retained. These compare
seasonal peaks, not the same calendar date or accumulated snowfall.

Publication restores verified cached maps/page sections after checkout or page
regeneration and checks source/rendered integrity before upload. The explicit
archive build is resumable and reuses completed years; the daily publisher does
not recalculate historical anomalies or download more SNODAS daily data. Stable
dated image paths and catalog entries are included. See the
[archive release guide](snodas-seasonal-anomaly-release.md).

The same production report showed weather coverage at **28/30 recent dates and
72/74 Explorer dates**, with no withheld wind overlays. These are remaining
source gaps to monitor through the existing retry mechanism, not snow-release
validation failures. This was a site-only publication, not a new measurement of
the full daily update or station refresh.

### November 15 PRISM comparison fixes: complete in production

The user confirmed the production release after successful staging review and
the production cache rebuild/publication steps. Completed changes include:

- Water-year maximum three-day precipitation ranks now compare matching
  October 1–calendar-date windows, with separately versioned, validated caches.
- Freeze comparisons distinguish verified no-freeze seasons from missing data;
  revised reference caches preserve event-frequency and coverage safeguards.
- Spring last-freeze departures have provisional-season guards. Overdue first
  freezes have separate delay lower bounds without inventing observed dates.
- Freeze category boundaries, leap-calendar display and configured reference
  labels are corrected; tied-zero precipitation ranks have clearer explanations.

Targeted regression tests and synthetic visual reviews preceded staging and
production review. Monitor subsequent daily runs for cache reuse and seasonal
freeze behavior. The optional higher minimum wet-day count for intensity ranks
remains deferred pending a coverage/runtime assessment; the current minimum and
percentile algorithm are unchanged. See [assessment and cache migration notes](prism-code-review-fixes.md).

### November 17 Interactive Snow and automatic updates - production complete

The user confirmed the corrected release in staging and production, including
the publication-order fix at `bf159b6`. Current Conditions in Interactive Maps
now includes observed SWE, departure from median, supported percent of median
and exact seven-day net SWE change. Zero observed SWE is transparent and remains
0.00 inches in point tables; low typical snow, unsupported references and missing
data remain distinct. The historical pilot example is not in operational builds.

The shared daily/site-only workflow follows the verified Current Snow release,
reuses unchanged bundles, invalidates them on date/source/endpoint revisions,
and reconciles reset generated pages through the normal cached Snow quality
gate. A new season without a verified snapshot waits rather than substituting
the prior season. No new cron entry or cache transfer is required.

The initial grouped-Snow checksum failure stopped upload safely. Snow is now
reconciled before catalogs, synopsis and grouped pages record image hashes;
all validation guards remain enabled. Corrected staging publication completed
in 7m 06s; production completed in 7m 08s. Production evidence:

- 54/54 current and 352/352 historic maps passed validation.
- Source and rendered viewer checks passed for the November 17, 2026 Snow
  release, with seven-day change available: 180 assets, 109,252,882 bytes.
- Snow workflow reported `READY`, one snapshot and four metrics, in 7.766 seconds.
- Production's separate weather check retained one missing CORe date:
  29/30 recent and 76/77 Explorer dates, with no wind overlays withheld.

Snow viewer integration, automatic updates and the ordering correction are
complete; no promotion remains. Confirm the next scheduled production run's
`Interactive Snow: ready/reused` line and date separately. Continue monitoring
weather retries, monthly rollover and mobile memory/network performance. See
the [completed release and operational guide](interactive-map-snow-daily.md).

### November 18 merge into main and VM transition - complete

PR #1 preserved the feature history with a merge commit: 48 reviewed feature
commits, 503 changed files, and no competing main-side changes. The reviewed
head `72bb3bb` and merged `main` have identical tracked file contents. Review
corrected one obsolete synopsis publication-order test assertion; no production
code needed changing during review.

Clean-source verification passed 3,878 R assertions across 143 test files with
zero failures, errors or test warnings. Eighteen JavaScript suites passed,
including native PRISM/Snow payload checks; syntax checks passed for 481 R
files, 19 JavaScript files and six shell scripts. One live RCC-ACIS integration
test and one optional generated weather-preview check were skipped. There is
no tracked GitHub Actions workflow; these are local checks, not CI results.

The laptop fast-forward completed after a transient Git index lock cleared.
Generated page edits are saved in stashes; untracked experiments and cached
data were preserved. Staging and production VM checkouts then moved to
`e1deb03681f286f7f6a7c7b5eac60a3ddc729ec6`. Both runner readiness checks
finished with exit 0 on November 18, with the correct separate destinations,
required packages/tools and seed assets. Production's "Local staging preflight:
INCOMPLETE" label reflects its live destination, not a failed dependency check.
AWS permissions, machine capacity and a new full publication were not tested by
those readiness checks.

No merge/promotion task remains for this baseline. Keep VM releases pinned and
use new `codex/...` branches from updated `main` for subsequent increments.
Record the next scheduled production result separately; GA4 Realtime, source
freshness/retries and the December 1-5 monthly rollover remain follow-ups.

### November 21 historical station viewer — production complete

The user confirmed production appearance on November 22 after successful
staging review and the November 21 production run (finished at 18:08 Arizona
time). The production report showed:

- Published in **26m 59s**, runner exit **0**; station page date **November 20**.
- **62 station records / 51 mapped**; **5,948 historical annual chunks** passed
  full checks in both staged and rendered output, with matching page dates.
- History **READY**: **12 rebuilt, 5,936 reused**, **zero extra observation
  requests**, and **16.153 s** history preparation. That timer does not measure
  the complete station staging, Quarto render or S3-upload overhead.
- **6,018 files copied** when preparing the production overlay. This release
  copy count is not an annual-recomputation count or a steady daily baseline.
- Daily weather coverage **30/30 recent and 81/81 Explorer dates**, no pending
  dates/withheld winds/unknown overlays; all **60 weather means / 180 maps**
  available without deferred or unavailable periods.
- **54/54 current and 352/352 historic map checks** passed. Monthly Climate
  remained complete through October 2026 with no new requests.

The persisted `SWC_STATION_HISTORY=true` production setting uses the existing
daily cron. Stable code-text signatures, affected-year reuse, timestamp
preservation and atomic station-page retention protect subsequent updates.
Both short and long saved browser CSVs passed user review. Full-record browser
loading remains bounded; phone-width laptop checks passed, while physical-phone
and slower-network measurements remain separate follow-ups. No further feature
promotion is pending. See [daily release and validation guide](station-history-daily.md).

## Priority order and working sequence

This is the proposed working order, with one feature increment active at a time.
It preserves all backlog items below; priority is not a commitment to deliver
every candidate. A deadline for the external monthly-map deliverable would move
that work ahead of discretionary features.

| Priority | Work | Next bounded step and completion evidence |
| --- | --- | --- |
| P0 — ongoing operations | Monitor the confirmed production release | Historical Station Conditions and automatic refresh are confirmed complete in production November 22, following the successful November 21 workflow and full payload checks. Check the next scheduled history/Snow refresh and reuse; monitor plotting warnings, weather freshness/retries and the December monthly cycle. GA4 Realtime collection still needs confirmation. |
| Complete — monitor | Streamflow, flood context and automatic daily updates | User confirmed production November 29: 32 gauges, linked hydrographs and historical categories, 29 NOAA matches, 22 threshold sites and 18 impact sites; one collapsed section, Explorer jump navigation and bounded daily refresh. Staging live NOAA refresh used one request in 2.93 s. Monitor the next scheduled production run separately. See [production guide](streamflow-production.md). |
| Complete — monitor | NWS hazards and automatic daily updates | Production confirmed November 23 at `9d3a191`: 2,073 events, no stale/deferred/pending windows, source/rendered checks passed. Daily refresh used two requests in 85.264 s; full publication took 29m 46s and exited 0. Monitor the next scheduled cron run. See [daily guide](nws-hazards-daily.md). |
| Complete — scheduled retention verified | Daily Explorer backfill | WY2025 and WY2026 (730 completed-year dates) plus current conditions are connected and published. December 7 scheduled production verification passed all four source/rendered archive marker checks and connected navigation checks. Additional years are not selected. See [scope below](#daily-explorer-backfill-scope). |
| Paused — no map deletion | Storage cleanup | Laptop and both VM audits and verified recovery bundles are complete. Fresh-reference/checksum preflight is implemented and tested locally, with deletion disabled and the production-run gate unverified. Review completed transfer packages after today's run; resume map cleanup separately if useful. |
| Complete — monitor | Merge into main and align laptop/VM checkouts | PR #1 merged November 18 at `e1deb036`; laptop `main` and both pinned VM checkouts match. Reviewed source passed 3,878 R assertions and 18 JavaScript suites; both VM readiness checks exited 0. No new publication occurred. Confirm the next scheduled production run separately. |
| Status reconciliation — no new build selected | Historic Years release records | Older entries still describe archive staging as pending after the later promotion work. Reconcile the VM release bundles, rendered year coverage and release notes against the WY1896-WY2025 target before assigning new archive development; do not repeat accepted map builds solely to fix stale roadmap wording. See [release guide](historic-monthly-backfill-staging.md). |
| Complete — monitor | Daily Explorer local storm reports | Production refresh and report publication checks were confirmed alongside November 23 hazards: 897 reports across 84 report dates, with no stale or missing report dates. Counts, timing alignment, coupled table and Reports in view remain live. See [daily guide](storm-reports-daily.md). |
| Complete — monitor | 42-gauge expansion and grey-box fixes | User accepted production December 1 at `ccb5034`: full daily publication 39m 31s, exit 0; 42 gauge requests in 10.07 s; NOAA 35 matches/26 threshold/20 impact sites in 6.36 s. Source/rendered rosters, timeline populations, six sizing assets and both archive years passed. Automatic expanded42 updates enabled. See [promotion evidence](streamflow42-production.md). |
| Closed — no further optimization selected | Update-cycle efficiency assessment | December 4 user decision: the preliminary 5–10 minute potential saving does not justify additional caching/rendering/validation complexity. Measurements and cache provenance are recorded; full staging cycle passed with 899 spans and zero failures. Retain tested instrumentation, conditional fingerprints and the stale-metadata correctness repair. No total-runtime saving is claimed. Viewer/browser performance was not assessed and no new viewer work is selected. See [closure evidence](update-cycle-assessment.md#december-4-assessment-closed-stability-release-closeout). |
| Complete — scheduled production verified | Daily-run maintenance release closeout | December 7 scheduled run `20261207T150002Z-2223656` PUBLISHED in 57m 25s, no workflow error; success marker advanced and accepted commit/configuration unchanged. Wildfire READY with 13 requests, zero retries pending, 44.67 s; all 42 gauges, dated flood context, hazards/reports, 62 station histories, sizing assets, timeline counts and both archives passed. Maintenance acceptance is complete; efficiency work stays closed. See [release evidence](wildfire-daily.md). |
| Complete — scheduled production verified | Synopsis impact highlights, seven-day history and automatic daily updates | December 12 production check: PUBLISHED for December 12 with data through December 11; impact coverage READY, four saved editions, zero additional requests and 1.374 s impact preparation. Source/rendered dated evidence, history menu and success-only snapshots passed. Human-readable reporting windows, individual event/discovery dates and Windows preview encoding fixes are accepted in production. Retain ordinary coverage/retry monitoring. See [completion evidence](#december-5-request-daily-explorer-extremes-and-impacts). |
| Requested — future impact mapping | Monthly and seasonal impact summary maps | December 5 request: scope storm-report maps and complementary hazard, Streamflow/flood and wildfire summaries for useful monthly/seasonal periods, with rolling, water-year or event windows where appropriate. Begin with cached local storm-report examples, linked details and type summaries; review coverage, counting, labels and workload before integration. See [scope](#december-5-request-monthly-and-seasonal-impact-summary-maps). |
| Complete — scheduled production verified | 30-day Home impact summary and automatic daily updates | December 14 production verification: PUBLISHED with data through December 13; 358 storm reports, 22 wildfire discoveries, 3.197 s preparation and zero additional requests. Compact Home thumbnail, full-resolution shareable PNG, readable labels, summary tables, matching cutoff and source/rendered assets passed. Synopsis, 42 gauges/flood context, wildfire and both archive years passed. Optional hazard/Streamflow Home layers remain future work. See [completion evidence](#december-9-request-recent-impact-maps-on-home). |
| Complete — monitor | Historical Station Conditions and automatic updates | Production confirmed November 22 after the November 21 full daily run: two tabs, full-record custom dates, linked chart tables and daily CSVs for 62 stations/5,948 annual chunks. Twelve chunks rebuilt and 5,936 reused in 16.153 s preparation, with no extra observation requests. Source/rendered data and page-date checks passed. See [release guide](station-history-daily.md). |
| Complete — monitor | Interactive Snow viewer and automatic updates | User confirmed corrected staging and production November 17, including ordering fix `bf159b6`. Four Snow metrics follow the verified Current Snow release, preserve native cells/masks and transparent zero SWE, and refresh automatically in daily/site-only publication. Source/rendered checks passed for November 17 with seven-day change available; 54 current and 352 historic maps passed. Confirm the next scheduled run separately. See [release evidence and workflow](interactive-map-snow-daily.md). |
| Complete — monitor | Raster plotting geometry fixes | User confirmed staging and production November 17 at `d00e5b9794a22cbf4c69222a913f31bccf00a2fe`. Native-size tiles protect sparse/singleton axes; dense maps retain the fast path. The two freeze-free products were rebuilt from cached grids. Local 63-field audit, seven-pair comparison and geometry/current/freeze/snow regression checks passed. No statistical-cache migration. See [findings and rebuild guide](raster-plot-geometry.md). |
| Complete — monitor | PRISM comparison code-review fixes | User confirmed production November 15 after staging and cache rebuilds. Matched-date maximum ranks, freeze support/season guards, overdue lower bounds, category boundaries and configured labels are live. Monitor cache reuse and freeze-season behavior; a higher wet-day-intensity minimum remains optional. See [assessment](prism-code-review-fixes.md). |
| Complete — monitor | Station loader, monthly manifest and browser freshness repairs | Production publication/header checks and the November 13 scheduled run close all three fixes. Retain automatic cache-policy handling, release reconciliation and station-loading regression checks. |
| Complete — monitor | Template conditions synopsis | Seasonal snow narrative, dated supporting evidence and matching weekly-temperature maps are confirmed live November 9. Retain seasonal tests, reference/coverage guards and successful-publication comparisons. AI and the daily AI page remain deferred. See [scope](conditions-synopsis-scope.md). |
| Complete — monitor | Stable URLs for all published map images | User confirmed production promotion November 10. Predictable latest endpoints, dated links, searchable HTML/CSV/JSON catalog and publication integrity checks are live. External project embedding and any Arizona-only export remain separate follow-ups. See [contract](map-hotlinks.md). |
| Complete — monitor | Station seasonal precipitation histories | Water-year, cool-season and monsoon comparisons are confirmed live. Retain completeness guards, matching-date comparisons and the hatched incomplete current-season bar. Regional historical maps remain separate. |
| Complete — monitor | Recent-period weather means and automatic retries | User confirmed production November 12: 7-/30-day 500-mb heights, 250-mb jet/flow and PWAT overlays; daily integration, cached reuse, revision invalidation, persistent CORe/mean retries and reporting. Weather anomaly baselines remain separate. |
| Complete — monitor | Historic seasonal snow anomalies | Production confirmed November 14: 21 years/84 snow maps, including 42 anomaly companions, passed rendered checks. Cached staging, resumable archive builds, reference/support guards and stable dated catalog links are live. No daily historical recalculation or new SNODAS downloads. |
| Complete — monitor | Station daily-chart normals, records and interactions | Daily normals/records were confirmed live November 10. Linked chart dates, selected-period CSV exports and the seasonal disclosure/layout refinements are also confirmed in production November 12. Retain coverage and source-record safeguards. |
| Complete — monitor | Monthly station climatology | Confirmed production November 12: 1991-2020/full-record selection, monthly distributions/extreme years, linked tables, coverage and calendar/water-year ordering. Daily annual-cycle climatology views remain optional future extensions. |
| Complete — monitor | Climate of the Region page and 39 maps | User confirmed production November 15 after local and VM staging review. Precipitation, Temperature and Seasonal comparison tabs; shared periods, selected/all-metric views and seasonal total/share choice. Fixed 1991–2020 references, portable cached publication, rendered validation and 39 stable catalog links are live. No new daily downloads or recalculation; historical extremes remain separate. |
| Deferred until spring 2027 | Station heat metrics | Scope station-appropriate temperature thresholds, counts and departures; reuse existing hot-day/warm-night screening. No implementation before spring 2027. |
| Alongside increments | Operational maintenance | Track freshness and source revisions, station audit age, raster warnings and measured cache/runtime behavior. Address specific failures promptly; schedule broader profiling as its own bounded task. |
| Later — scope before building | New sources and statistical extensions | Gauge conditions, historical odds, historic-season integration, custom-period historical comparisons, ENSO composites and further SPI products. Custom station dates are complete; storm reports/hazards and Explorer backfill have their own release/scope entries above. Each new extension needs its own source/method/performance assessment. |
| Complete — monitor | Interactive Maps and automatic refresh | Initial production release confirmed November 17 at `1c23270adfe1f17e47ff7f0cb9a4519f20a87f56`; the completed Snow extension brings the current choices to 43, alongside seven daily views, 28 monthly choices, linked point tables and automatic cached publication. Scheduled-run confirmation, monthly rollover and phone/throttled-network performance verification remain follow-ups. See [initial workflow](interactive-map-staging.md) and [Snow extension](interactive-map-snow-daily.md). |
| Later — polish | Consistency and optional interactions | Shared city-label styling, historic RONI labels at the next archive refresh, custom Analytics events and remaining documentation reconciliation. |

November 18 status: PR #1 is merged; laptop and both VM checkouts match the
reviewed main baseline and VM readiness checks passed. Interactive Maps,
automatic Snow refresh, the grouped-Snow publication-order correction and the
final layout are confirmed in production.
No promotion remains for these or the previously
completed station, weather, snow, regional climate and PRISM comparison releases.
Observe subsequent scheduled-run behavior and monthly rollover separately.
Heat metrics remain deferred until spring 2027; AI remains deferred. External
dashboard embedding/Arizona-only exports and GA4 Realtime remain follow-ups.

### Next increments — recommendations pending selection

December 4 closure supersedes the optimization recommendations and pending
staging-measurement wording in the dated assessment entries below. Those entries
are retained as development history. Complete the maintenance release's normal
production verification separately; do not start the proposed station-cache,
archive-reuse or rendering changes.

December 4 station substage instrumentation implemented locally: refresh/input
planning, per-UID thresholds/freeze/period summaries, chart normals/records and
monthly references, seasonal/page work, audit, history, copying and snapshot
validation now use the shared parent-linked timing events. Offline tests passed
for unchanged values/JSON and preserved failure/last-good staging protection;
existing station, history, fingerprint and publication regression suites passed.
A synthetic local demo and reader aggregate exclusive category/UID times to
avoid nested double-counting. No request/cache policy or operational algorithm
changed, and no VM code/settings were updated. Real full staging measurements
and any performance savings remain pending. See
[local station timing checks](station-update-timing.md).

December 4 dry-spell assessment implemented locally: a bounded read-only cache
audit checks selected target/previous-day metadata, cache checksums, source
signatures, layer dates and existing leap/reference-sample guards. A synthetic
benchmark exercises the unchanged builder for reuse, next-day increments,
three-day jumps, explicitly stepped catch-up, historical revisions, leap days
and year boundaries, with exact direct-control/missingness comparisons. The
first synthetic runs passed; stepping was not inherently faster on tiny grids.
Local November 3/4 audit showed valid reuse/incremental candidates. This does
not reconstruct the VM's December 3 cache branch or explain every operation in
the full 22m 42s map-family span. Reports and synthetic caches stay under
diagnostics; no operational cache, algorithm or VM setting changed. See
[local audit and benchmark commands](dry-spell-cache-review.md).

December 3 first efficiency change implemented locally: pre-publication source
fingerprinting is conditional when existing force/Streamflow/Wildfire flags or
an absent valid marker already require publication. Ordinary unchanged-source
comparison, publication validation and fresh post-render success markers remain.
Offline regressions passed for all required-publication branches, unchanged and
changed sources, preview, validation/upload errors and final fingerprint failure,
including inherited staging feature settings. No VM code or settings changed;
staging acceptance and measured savings remain pending. See
[local verification commands](conditional-fingerprint.md).

December 3 local timing instrumentation: shared run/span start/end events now
cover individual map families, daily components, cached staging, asset
versioning, connected staging, Quarto rendering, validation, fingerprints and
separate upload/metadata passes. Existing map-family timing rows are retained
on error exits. Offline checks exercise real dispatch/publication orchestration
with mocked external work, preserve values/errors and validation gates, and
check that nested timing context is restored. A synthetic local demonstration
and report reader are available; those durations are not runtime benchmarks.
No VM code, current job, production setting, cache policy or publication has
changed. Staging acceptance and representative real timings remain pending;
no performance reduction is claimed. See [local test commands](update-cycle-timing.md).

December 3 efficiency assessment started locally: a standalone read-only log
and VM resource collector is prepared and fixture-tested. It can run from
`incoming` while production continues, without a checkout update, daily lock,
source request, project-tree scan, render or publication. Collect bounded recent
runner logs plus a short CPU/memory/I/O sample, then repeat after completion.
Separate incomplete runs, readiness checks and promotion-wrapper duplicates;
do not sum overlapping component timers or infer unmeasured render/upload time.
Initial VM evidence: December 2's 58m 58s scheduled workflow included a 10m 43s
PRISM map-products stage, versus skipped maps in December 1's 39m 31s rerun on
the same commit. December 3's partial capture shows 10m 25s for that stage.
New-date workloads also rebuilt four Explorer dates and 62 current annual
station chunks. A short VM sample showed one-core R activity with ample memory
and zero I/O wait. Prioritize per-map-family and staging/render/validation/upload
timings; the latter stages lack separate wall times. These are investigation
targets, not proven avoidable work or measured savings. Check the completed
December 3 run and its queued freshness retries separately. See
[collection commands and limits](update-cycle-assessment.md).

December 3 storm-report refresh decision: retain the existing daily refresh of
the latest 14 UTC report dates and its missing-date/failed-request retries.
Broader late-report revision polling, weekly extended lookbacks and rotating
archive-month checks are deferred to a **low-priority future review**, behind
update-cycle efficiency work. Reports added or corrected outside the 14-day
window may remain absent or unchanged unless their dates are already queued for
retry or missing. No refresh implementation, schedule or production setting
changes are selected for this follow-up.

December 1 release acceptance supersedes the pending staging/production wording
in the smaller-watershed and frame-sizing checkpoints below. All ten reviewed
additions and the grey-box fixes are live. Historic Years links into the existing
Explorer remain the agreed development topic to revisit after the operational
efficiency review; no additional archive years or gauge additions are selected.

December 1 efficiency follow-up requested: after the current short-term tasks,
review the increasingly slow update cycle. The user reports a 1h 8m production
daily run and a slow in-progress staging site update. Record full-run and
per-stage timings for representative daily and cached publication runs, along
with VM resource use and any overlapping jobs. Separate downloads/processing,
copying and reference scans, validation/hashing, Quarto render and S3 upload
before choosing optimizations. Preserve publication checks, source freshness,
automatic retries and archive retention while reducing avoidable repeated work.
This is queued work, not a request to change or stop today's running job.

November 30 smaller-watershed local pilot implemented: 12 candidates assessed
through November 29; ten passed historical/recent-flow eligibility, Wet Beaver
Creek was stale and Rio Nambe had no numeric observations in the review window.
NOAA checks found six matches, five missing records and one out-of-service site.
The isolated map/table/hydrograph preview includes all exclusions. After the
initial anonymous rate-limit interruption, the user completed three keyed
32-versus-42 warm live pairs: all complete/passed; expanded 15.10-26.88 seconds,
added 2.70-13.01 seconds, 42 requests and about 330 KB. Geographic/redundancy and
management review retains all ten for an isolated 42-gauge staging trial, with
explicit imported-water, reservoir and diversion notes and no unregulated-flow
claim. A verified public-cache bundle, roster-aware review validators and
staging-only publication scripts are prepared. The user accepted that isolated
staging review. Standard daily integration is now implemented behind the
explicit expanded42 setting: verified new-site cache/state seeding, unchanged
USGS warm runtime/request gates, six rotating NOAA references plus one regional
inventory request, roster-aware publication checks and full timeline population
validation. The full standard staging daily run remains pending. Its wrapper
enables subsequent 42-site staging runs only after acceptance checks pass;
production remains on the 32-site default until separately promoted. See the
[full daily staging guide](streamflow-expansion-daily.md).
See [review and staging commands](streamflow-expansion-staging.md) and the
[local eligibility/workload guide](streamflow-small-watershed-pilot.md).

November 30 next development scope: assess smaller-watershed Streamflow gauges
locally before expanding the accepted 32-site production roster. The proposed
screen contains 12 named candidates (six AZ/six NM), with a possible first
addition of 6-10 after checking freshness, the primary daily discharge series,
historical support, regulation/diversions, geographic redundancy and NOAA
context. Proposed daily cost gate: retain the existing 60-second combined
Streamflow target and demonstrate no more than 15 seconds of added incremental
runtime across repeated live benchmarks; bootstrap/reference downloads stay
outside the daily cycle. Neither the count nor final sites are approved yet.
Keep daily mean context distinct from instantaneous flood peaks. The current
32-site implementation contains fixed-count checks that must become roster-aware
in an isolated pilot before any operational expansion. Historic Years links
remain the next agreed topic after this work. See
[smaller-watershed scope](streamflow-small-watershed-scope.md).

November 30 production layout follow-up (deferred by user to the next update):
December 1 update: the event-frame sizing fix is implemented and verified
locally, including zero-match filtering, guidance growth/shrink, date changes
and a 430-pixel viewport. Wildfire now reports intrinsic content height; the
hazard bridge drops its extra allowance. Coalesced updates and stable gutters
guard against resize feedback. Staging/publication remain pending; see
[frame-sizing review](explorer-frame-sizing.md). The original report follows:
remove the unused gray area beneath Wildfire events and the smaller area below
NWS watches, warnings and advisories. Wildfire currently reserves a fixed
1,700-pixel iframe; unused document space can expose the root background.
Hazards report measured main-content height plus 24 pixels, so review their
outer margin/padding and background as part of the same fix. Use content-aware,
stable sizing without restoring date/period resize jitter. Verify opening and
closing help/details, changing selections, table pagination and narrow screens;
do not clip content or leave excess blank space. This entry schedules the fix;
no application, cache, configuration or production files were changed for it.

The wildfire development checkpoints below are retained as history; the
production-completion entry above is authoritative for current status.

Earlier November 30 checkpoint (superseded by production completion above):
the user confirmed the corrected
timeline and wildfire interface. Standard Explorer/daily-workflow integration
is now prepared for a full staging daily test. Refresh is opt-in, reuses
historical caches, caps each run at 12 HTTP attempts and retains verified dated
data with explicit retry/coverage notices on failure. The standard connected
seal owns the reviewed timeline assets, updated wrappers and wildfire payloads.
Local workflow/cache/publication tests passed; live VM timing and full staging
daily acceptance remain pending. No production or permanent scheduled opt-in
has changed. See [daily staging guide](wildfire-daily.md).

Earlier November 30 wildfire staging preparation: an isolated trial builder, verified
public-cache seed exporter/importer and staging-only shell runner are ready
for testing. The seed contains 206 files (about 5.5 MB compressed); maps and
both archive releases are reused on the VM. The runner checks the published
staging source seal before upload, validates shared controls/counts and uses
a separate wildfire-trial prefix. Production and automatic wildfire refresh
remain unchanged; staging execution and visual acceptance are pending. See
[staging guide](wildfire-staging.md).

November 29 local Explorer integration: wildfire events now share the connected
Explorer date, region, trailing 1/7/30-day summary window and precipitation-map/
UTC timing controls in a local overlay. One collapsed section provides the
map, linked table and incident details with lazy data loading. A
compact pair of daily rows adds new wildfire counts and gauges above the
historical 90th percentile below Reports/Hazards. Hover details retain other
fire activity counts, low/high flow and eligible-gauge denominators. Added
timeline selectors and large summary text were removed after local review.
Seven- and 30-day display grids center the selected date; row labels follow
measured row centers in short and long windows. Independent weather-mean/
90-day flow choices retain their meanings and are explained on the page.
The local review covers 735 dates, including both archive years; the laptop's
current cache ends October 5, 2026. Initial expanded source preparation used
43 new requests, 14.71 MB and 96.61 seconds; incident bundles total about
5.1 MB and are loaded only when needed. Tests passed for 3,600 real-data count
comparisons and existing product-control regressions; browser checks confirmed
shared timing, regions, period changes and linked counts. Older unknown-out-date
incidents are not assumed ongoing across year boundaries. Local user review,
staging and operational daily integration remain pending. See
[local integration guide](daily-explorer-wildfire-local.md).

November 29 wildfire local pilot: source assessment and the isolated AZ/NM
viewer are implemented and validated; user review is pending. Current,
May–August 2025 and January 2025 cases contain 1,710 incident records in total,
with separate wildfire/prescribed filters, linked map/table/details and a
map-bounds summary. Initial build used 27 requests, 8.58 MB and 38.29 s; the
viewer is about 1.39 MB. Offline replay used zero requests and about 16 s.
A quiet current-only live benchmark used three requests, 6 KB and 0.97 s;
busy-season production overhead is not established. Historical details and
footprints are explicitly latest archived records, not daily reconstructions.
Twenty-six R assertions and JavaScript filters/CSV checks passed; desktop
browser selection/search and period labels were checked. No staging or daily
integration has occurred. See [pilot guide](wildfire-pilot.md).

November 29 local symbol refinement: five acreage-size classes, distinct fire
type colors and a recorded-period-end status filter/legend now accompany the
points. Fire-out dates distinguish out before the endpoint, out at/after it,
unknown and contradictory dates; containment never substitutes for an out date.
Selection preserves size, and hover/table/CSV/map-bounds summaries share status
categories. Cache-only rebuild, R/JavaScript tests and browser status filtering
passed without source requests. Historical cases remain discovery cohorts;
carry-in fires and incomplete incident timelines need further assessment before
claiming complete burning/activity coverage for a summary period.

November 29 activity-selector refinement supersedes the discovery-only limit:
the right panel now filters newly reported (discovery date), ongoing at the
endpoint based on a later recorded out date, out during the period, unknown
status and contradictory dates, with an All available reset. Categories can
overlap; counts follow map bounds/other filters while selection filters the
map, table and CSV. The local period selector recalculates these categories;
standard Explorer controls remain unchanged pending integration. Known dated
carry-ins add 61 May–August and 37 January incidents. Older missing-out-date
records are counted as a coverage gap, not assumed ongoing. The incremental
local expansion downloaded 95 KB in 14 requests; the expanded viewer is about
1.50 MB. R and JavaScript tests cover carry-ins, unknown status and interval
boundaries; browser review confirmed activity selection survives a period
change and counts/table update. Physical-burning history remains unsupported.

November 29 selection: the user chose wildfire events as the next development
workstream, beginning with an AZ/NM source, date-coverage and workload assessment
and a local pilot scope. Proposed interactions reuse a map, linked table and
selected-incident details, with point locations when perimeters are missing.
Assess reported incident acreage separately from mapped perimeter area and
retain source observation/update times. Historical geometry availability
determines how the pilot can follow Daily Explorer dates; a final or current
perimeter must not be labeled as the shape on an earlier day. Production or
daily-workflow integration is not selected yet.

Agreed follow-up order: revisit smaller-watershed gauges after the wildfire
work, then Historic Years links to the existing Explorer. These remain scoped
follow-ups, not authorized network expansion or new archive builds. Broader
performance work remains deferred; the wildfire pilot must still measure
incremental requests, runtime, payload size and browser loading.

**Raster plotting fixes are complete in production.** The user accepted local,
staging and production review November 17 at
`d00e5b9794a22cbf4c69222a913f31bccf00a2fe`. The shared helper uses native-size
tiles for sparse/singleton axes and the raster fast path for dense grids. The
local 63-field audit eliminated six raw shared-helper warnings; first/last-freeze
maps already had explicit geometry. Freeze-free length and its departure were
rebuilt from cached derived grids for publication. Seven before/after pairs
included pixel-identical dense controls and a synthetic silent-spacing failure.
Numerical grids, masks, references and comparison caches are unchanged. No
release step remains. Observe the next scheduled run separately. See
[findings and rebuild guide](raster-plot-geometry.md).

The historical station viewer and daily workflow are now also complete in
production. On November 22 the user deferred performance improvements until
after more development items. Select and scope one useful site addition next;
regional precipitation evolution, regional snowpack evolution and custom-period
station context are candidates for discussion, not authorized implementations.
Preserve the later profiling plan and distinguish physical-phone/slower-network
checks from the completed phone-width laptop review.

Product-specific freshness/coverage visibility remains a possible usability
increment: show the data-through date, lag and missing coverage clearly and link
users to the relevant product. GA4 Realtime collection verification is a separate
small closeout. These are recommendations, not newly authorized implementation
work. Preserve the archive planning history below;
reconcile its release status before assigning more archive builds.

**November 18 approved local Historic Years pilot:** use WY2002, WY2005 and
WY2020 as contrasting review examples. Each year has precipitation total,
precipitation percentile rank, mean temperature, temperature departure and
temperature percentile rank for October-September, October-March, April-June
spring and July-September monsoon, plus September SPI-12. The user approved
the spring addition and revised monsoon window so the three seasons cover
all twelve months without gaps or overlaps; the monsoon window differs from
June 15-September 30. This changes only the Historic Years pilot definitions,
not existing station or operational seasonal products.
That is 21 maps per year and 63 maps overall. Retrospective ranks use the common
complete-water-year record from WY1896 through the latest completed September,
including later years when describing historical targets. Temperature departures
use matching 1991-2020 seasons; SPI retains the existing fixed calibration and
support/fit guards. Preserve tied-record and common-zero precipitation safeguards.

The isolated builder `scripts/build-historic-monthly-pilot.R` uses verified
monthly caches without downloading or writing shared SPI fits. Its diagnostic
reference windows and checksummed outputs are resumable. The local gallery
compares years with linked period/metric controls; September SPI is restricted
to Water year. Cached daily-derived precipitation totals, where present, provide
a separate numerical comparison report. Existing daily ranks have a different
reference record and high/low temperature departures are different metrics;
do not require identical results or replace them silently. Review via
`scripts/check-historic-monthly-pilot.R` and
`scripts/preview-historic-monthly-pilot.R` before any site integration.

Initial local verification November 18, before the spring/monsoon revision:
all 48 products built and passed saved-grid
rank/departure/SPI, mask, source and output-checksum validation. An unchanged
rerun reused all 48 maps and all three reference-window caches with zero requests.
Twenty-three focused R assertions and 84 selector combinations passed, with
browser review of SPI period switching/restoration and single-year filtering.
All 396 existing PRISM archive page/image files remained byte-identical. The
six comparable precipitation-total grids had mean absolute monthly-versus-daily
cell differences of about 0.0003-0.0013 inches; this is diagnostic agreement,
not a rule permitting automatic replacement. The user accepted that initial
visual review, then selected April-June spring and July-September monsoon.
The expanded 63-map pilot requires renewed local review. No operational page,
catalog, update workflow or deployment is changed. Updated checks enforce
the four periods, all 21 products per year, and reconstruction of full-year
precipitation and day-weighted mean temperature from the three seasons.

Expanded local verification November 18: all 63 maps built with zero requests
and passed rank/departure/SPI, mask, window, gallery and checksum checks. Seasonal
precipitation sums and actual-day-weighted temperatures reconstruct each full
water year, including leap-year handling. Twenty-six focused R assertions and
112 selector combinations passed. All 396 existing archive page/image files
remain byte-identical. The 63-map gallery is ready for user review; no existing
maps or pages have been replaced.

Local precipitation display refinement: retain the same total-precipitation
breaks and range, but anchor each intended colour to its category midpoint.
This prevents unequal low-amount bins from collapsing toward white; the first
five classes have stronger, decreasing-lightness separation. The 63-map pilot
was refreshed with no downloads, and all 15 numeric TIFFs remained byte-identical.
A regression check covers actual class-midpoint colour mapping and low-bin
contrast; the focused R tests now pass 31 assertions.

Local page integration November 18: the user accepted the maps and selected
an isolated three-page layout review before replacing the archive. Run
`scripts/build-historic-monthly-site-preview.R`, then
`scripts/preview-historic-monthly-pages.R`. The separate Quarto project lives
under `data/diagnostics/historic-monthly-site-preview`; the main site sources
and `site/_site` are unchanged. Its sidebar links the three pilot years, with
Water year / Cool season / Spring / Monsoon tabs and precipitation rank plus
temperature departure leading each period. Methods, retained daily-derived
October-March detail and Snow open as grouped sections below; WY2002 has an
explicit Snow-availability note. Historical RONI values/periods/source links are
preserved with the agreed magnitude/range-condition wording, not current CPC
official-status claims.

Verification: 45 focused page-assembly/preservation/checksum assertions passed;
all three rendered pages passed with 63 monthly maps, 12 retained daily-detail
maps and eight Snow maps. Browser checks covered period tabs, section expansion,
year navigation and image loading. All 396 original PRISM archive page/image
files remain byte-identical. No archive replacement, production navigation,
catalog or scheduled-workflow change is enabled by this local layout preview.

**Full existing-year local expansion selected:** discover the existing
`site/pages/archive/wy*.qmd` years rather than hard-coding a new archive span.
The current set is WY1982-WY2025: 44 pages, 21 monthly maps each (924), with
176 retained daily-derived detail maps and 84 available Snow maps. Build maps
with `scripts/build-historic-monthly-archive.R`, build/render the separate site
with `scripts/build-historic-monthly-archive-pages.R`, then run
`scripts/check-historic-monthly-archive.R` and open
`scripts/preview-historic-monthly-archive.R`. Outputs live in separate
`data/diagnostics/historic-monthly-archive` and `historic-monthly-archive-site`
folders; original archive pages/maps and the approved three-year preview remain
unchanged. The larger review sidebar groups years by decade.

Map batches checkpoint each year/period and hold an output-folder lock. Matching
pilot references, fits and approved maps can seed the new folder only after
signature/checksum verification, with cached paths rewritten to the new location.
Numeric checks also checkpoint verified input/output signatures; repeated checks
still verify source/output integrity, season partition and exact year coverage.
A partial year set cannot pass the all-existing-years validation gate. This is
manual local expansion, not a new daily-workflow dependency or download cycle.

Tooling verification: all 44 source pages passed content preservation and
idempotent page assembly tests, including historical RONI wording, daily-detail
cards and available Snow sections. A separate four-year end-to-end smoke test
added WY1982 to the three accepted years: 84 maps, 21 built and 63 reused, zero
requests. Its four rendered pages passed with 16 daily-detail and eight Snow
maps; unchanged numeric checks were reused on a second validation. All 396
original PRISM archive page/image files remained unchanged. The complete local
run subsequently passed: 44 years, 924 monthly maps (861 built, 63 reused),
zero requests; numeric validation PASS and rendered validation PASS with all
176 daily-detail and 84 Snow maps. The user accepted the local pages November 18.
Staging uses a separate portable publication bundle, with final map footers,
relative paths, exact year/product/date coverage and PNG checksums. Cached
reconciliation preserves the VM's Snow sections; monthly publication checks
run before S3 upload. Production promotion remains pending staging review.

November 13 local snow increment: the reviewed three-year anomaly maps now have
an isolated full Historic Years page preview with four snow cards, original
PRISM content, explicit peak/reference/display explanations and source/output
integrity gates. See [local review commands](snodas-historic-anomaly-preview.md).
The user accepted the local three-year page review. The next local increment
expands to WY2005-WY2025 (42 companions), removes pilot-only footer text in the
publication build, adds resumable/checksummed reuse, standard page staging,
dedicated publication validation and automatic dated catalog links. See
[archive build/release guide](snodas-seasonal-anomaly-release.md). Local checks
passed for all 21 years/84 snow images (42 companions), with zero rendered
failures, all 21 years reused on a second build, and 42 stable dated anomaly
catalog links validated. The user subsequently accepted the expanded local and
VM staging pages, and the November 14 production report above closes promotion.
The local-only wording here records development history, not a pending release.

### Daily weather means and automatic retries - production confirmed

The user confirmed the production release on November 12, 2026, after local
review, VM staging tests and promotion. **Feature delivery is complete.**
The production commit hash and new VM timing/coverage logs were not supplied
with this confirmation; do not infer them from laptop HEAD or pilot timings.

The live Daily Explorer includes daily, trailing 7-day and trailing 30-day
weather maps for:

- 500-mb heights with consistent colors and 6-dam contours.
- 250-mb jet/flow, averaging wind components before calculating speed and
  streamlines; this is not mean scalar speed or an extreme-wind product.
- PWAT with mean sea-level-pressure contours, terrain-screened 850-mb flow
  and H/L labels calculated from the selected period's mean pressure field.
  These are not tracked storms, surface winds, precipitation totals or IVT.

Periods use complete UTC days and all eight three-hour samples per day, native
Gaussian coordinates and shared map scales. No partial means, missing-day
filling or date substitution. Wind arrows require above-ground support at
every sample in the period. Anomaly maps/baselines remain separate future work.

Weather period controls averaging; Map view controls the grid of individual
days. Shared date controls, timeline, season/year changes and weather tabs
remain synchronized. Clicking a daily weather tile selects Daily. Missing
means offer Show daily map only when that exact daily map exists.

The existing daily VM runner updates daily CORe first, then builds/reuses
means from cached numeric fields. Source/output hashes invalidate affected
windows when inputs change. The default cap is three new/revised endpoints
per run, with checkpointed backlogs; there is no recurring historical download
for the means calculation. Runtime/count summaries appear in console and ntfy.
Mean failures disable only the means selector, preserving daily weather and
core publication. Staged/rendered manifest and PNG integrity are validated.

Automatic retry coverage is also complete:

- Missing/failed CORe dates persist in archive state and a visible retry queue.
  Least-recent attempts receive slots alongside the newest date; older gaps
  cannot be continually displaced by new failures.
- Failed dates refresh upstream indexes and selected fields, including after
  upgrade from an older archive state, rather than reuse a cached failure.
- Missing required mean inputs queue daily-date repairs even when daily PNGs
  already exist. Means retry after those input repairs.
- Deferred/unavailable mean endpoints stay queued beyond the recent 30-endpoint
  selection while retained in the Explorer. Completed repairs clear queues;
  build/request limits and complete-window safeguards remain in force.

Operational records:

- `data/processed/weather-circulation/{last-batch,retry-queue}.csv`
- `data/processed/weather-period-means/{workflow-status,last-batch,needed-dates,retry-endpoints}.csv`
- [Weather workflow, staging and promotion runbook](weather-period-means-staging.md)
- [Publishing configuration and retry behavior](publishing.md)

Tests cover missing-date recovery on subsequent runs, refreshing failed source
indexes, rebuilding both means after input recovery, retry fairness, aging
endpoints, revisions, cache reuse, selector combinations and publication
integrity. **Ongoing monitoring:** record the next scheduled run's timing,
cache reuse and queue changes; distinguish upstream delay from software errors.
Successful publication does not imply every source date is available.

Local prototypes remain reproducible with the seven-day, period-means and
combined Explorer preview scripts. Their default example ends October 5,
2026; these preview dates are not the production freshness date. The initial
nine-map period suite transferred 9,352,933 bytes for 99 missing selected
fields and took 55.71 seconds including acquisition; unchanged reuse took
2.16 seconds. These are laptop measurements, not production performance.

## Agreed additions and enhancements

**Historic ENSO labels at next archive refresh (October 28 request):** apply the
home card's neutral/weak/moderate/strong/very-strong RONI magnitude bands to each
historic page's documented DJF value, preserving its period, source version and
snapshot provenance. Use index-range wording rather than declaring an episode
from one value. Any historical official-status statement must use a source
applicable to that season; never copy today's CPC advisory onto historic years.
The current home card now separates latest three-month RONI magnitude from the
dated CPC operational status. Historic pages have not been regenerated for this
labeling change; include source checks, label tests and rendered review when
those pages are next refreshed.

| Workstream | Next bounded step | Relative effort |
| --- | --- | --- |
| Conditions synopsis / daily text summary (requested November 4, 2026) | Confirmed live November 9, including seasonal snow highlights and dated evidence links for quantitative selected bullets. Matching seven-day temperature maps and resource-integrity checks are included. Retain routine seasonal/source monitoring; AI remains deferred. See [implemented scope](conditions-synopsis-scope.md). | Complete; monitor |
| Recent-period weather means and anomalies (requested November 2, 2026) | 7-/30-day circulation/moisture means, daily updates and automatic retries are confirmed live November 12. Monitor runtime, revisions and source gaps. Calendar-matched anomaly baselines remain a separate feasibility/methods task. | Means/retries complete; anomalies deferred |
| Station water-year precipitation curves (requested November 1, 2026) | Live November 4 for 62 records: current cumulative precipitation, historical-year selection, WY1991-2020 mean and middle-50% band, record bounds, closest progression and interactive inspection. Historical/reference caches support daily builds. Review production cache timing; optional background curves remain deferred. | Live; monitor |
| Expanded Station Conditions summary periods (colleague request, December 15, 2026) | Isolated staging accepted. VM cached new-day/replay measurements were 16.550/5.535 seconds for all 62 stations, zero requests and exact-control agreement. Integrate both presets and reference reuse into the standard station builder, publication screen and full staging daily workflow; preserve the existing five periods and history tools. See [daily staging commands](station-summary-presets-daily.md). | Isolated staging accepted; standard daily staging test prepared; production pending |
| Historical seasonal and water-year time series (requested November 1, 2026) | Water-year, cool-season and monsoon station histories are confirmed live. Completed-year totals and a supported normal line reuse the cumulative-history catalog; the hatched current season-to-date bar is excluded from full-year comparisons. Regional summaries remain separate. | Station histories complete; monitor |
| Historical odds of reaching precipitation thresholds (requested November 1, 2026) | Pilot CW3E-style climatological probabilities of reaching fractions of full water-year normal given precipitation already observed. Validate Southwest seasonality, historical samples and uncertainty; benchmark cached historical remainder distributions before selecting monthly or daily updates and maps. | Moderate-large; methods validation first |
| Google Analytics (requested November 1, 2026) | Tag G-XS7RFBPW01 is included in the confirmed production release, gated to the production hostname/path and top-level views. Local/staging exclusions and embedded deduplication tested; GA4 Realtime collection still needs confirmation. See site-analytics.md. Custom interaction events remain deferred. | Collection verification pending |
| Historical snow anomaly companions | Complete in production November 14: WY2005-WY2025, 42 companion maps, 84 total snow images with rendered integrity checks. Preserve source/method guards, masks, cached staging and stable dated links; future source revisions/new years remain separate work. | Complete; monitor |
| Raster plotting warnings | Confirmed in production November 17: sparse/singleton cell geometry corrected; freeze-free length and departure PNGs rebuilt from cached grids. Dense controls remain pixel-identical and numerical caches unchanged. Monitor subsequent daily rendering. | Complete; monitor |
| Daily-update speed | Deferred November 22 until after more development items. Later profile consecutive new-date runs, cache-hit/miss behavior, PRISM references and station/staging/render/upload costs before changing products or cadence. | Deferred; moderate |
| SNODAS source revisions | Define a bounded recheck policy for already processed archives, provenance changes, and affected reference/map invalidation. | Moderate |
| Completed-year Daily Explorer | WY2025/WY2026 and current navigation are published; full staging retention and production publication passed. December 7 scheduled production verification confirmed both years and all four source/rendered release markers unchanged (730 archive dates). Further expansion is not selected. See [backfill scope](#daily-explorer-backfill-scope). | Complete; scheduled retention verified |
| Station metadata and additional extremes | Scope station/component history and historical extremes comparisons. Calendar-date plot records and the station climatology section are now bounded increments in the [November 6 scope](#station-and-regional-climatology-agreed-november-6-2026); heat metrics are deferred until spring 2027. Any additional formal indices need explicit periods, thresholds, completeness, ties and baseline definitions. | Variable |
| Station custom date periods | Complete in production, confirmed November 22 after the November 21 full workflow: 62 records/5,948 annual chunks, two tabs, linked historical tables and daily CSVs. Twelve chunks rebuilt and 5,936 reused; history preparation 16.153 s, zero extra observation requests. Automatic updates persist in the existing cron; source/rendered payload and page-date checks passed. Monitor subsequent scheduled reuse; physical-phone/network measurements remain separate. See station-history-daily.md. | Complete in production; monitor |
| Interactive raster map page (requested November 8, 2026) | Confirmed live November 17, including the Snow extension: 43 current choices, seven daily views, 28 monthly choices, native-cell queries, linked controls and automatic cached publication. Monitor scheduled production refresh/monthly rollover; measure outstanding mobile/network performance. Freeze-date extensions remain separate pilots. | Core and Snow complete; monitor |
| Shared city-label styling | Consider the smaller Daily Explorer labels for other maps; review representative precipitation, temperature and snow backgrounds before a site-wide rebuild. | Small-moderate |
| Station audit maintenance | Establish a repeatable full-record audit refresh cadence, visible audit age and automatic cautions; avoid a manual station-by-station approval requirement. | Moderate |
| Product freshness visibility | Weather activation/coverage audit is live. November 8 production reports 30/30 recent and 68/68 Explorer dates with no pending dates or withheld/unknown wind overlays, closing the earlier coverage-gap follow-up at this snapshot. Monitor recurrence; extend source-specific freshness reporting to PRISM, snow and stations later. | Small-moderate |
| Internal documentation reconciliation | Replace obsolete manual/unpublished/two-snow-map descriptions or clearly mark them as historical pilot instructions. Preserve useful reproducibility details. | Small |
| ENSO/RONI composites and analogs | Define season, variable, reference and sample membership before implementing configurable comparisons. | Large |
| Validated SPI module | Separately validate fitting, zero precipitation, reference period and SPI-1/3/6/12 behavior; do not substitute raw standardized precipitation anomalies. | Large |
| Daily weather and circulation diagnostics | Daily and 7-/30-day three-map CORe integration, retained backfill, automatic gap/mean retries and publication checks are live. Monitor source availability, queues and cache/runtime behavior. Anomaly baselines/additional fields remain separate; IVT remains deferred. | Live; monitor |
| Archived forecast discussions in Daily Explorer | Date-bound AFD/WPC links and the fixed-size embedded reader are live and user-tested. Metadata indexing and optional SPC/report sources remain future work. | Indexing effort pending |
| Long-term monthly PRISM maps | Monthly Climate rankings and SPI plus automatic revision-aware updates are live. January 1895–October 2026 inputs are verified. Stable monthly image exports and the 39-map Climate of the Region page are complete; external dashboard embedding remains unconfirmed. All 44 monthly-based Historic Years pages passed local review; staging testing is selected. | Core/reference pages live; archive replacement in staging preparation |
| Local storm reports and watch/warning polygons | November 22: local report review accepted; staging trial prepared with PRISM/UTC timing, daily count/type strip, distinct rain/flood markers, pinned selection and coupled table. Guarded staging publication validates reports and versioned assets while preserving existing weather maps. See [staging guide](storm-reports-staging.md). Viewer staging review passed. Daily refresh and retries are implemented and locally tested; see [daily guide](storm-reports-daily.md). Production and warning polygons remain follow-ups. | Full staging daily run pending |
| Historic-season station and Daily Explorer content | Decide which station summaries, extreme-event views and daily-map navigation belong in historic seasons; define retention, completeness and storage limits. | Longer-term; scope first |
| Hydrological observations and gauge-condition maps | The 32-gauge Streamflow network, historical context, NOAA thresholds/impacts and automatic updates are confirmed in production November 29. Any smaller-watershed expansion requires a separate eligibility and incremental-workload assessment. | Complete; network expansion optional |
| Hydroclimate home dashboard | Dashboard layout, map-matched summaries, linked condition cards and RONI/CPC context are live. December 14: local cached regional precipitation progression pilot covers AZ, NM and combined water-year, cool-season and monsoon curves, with seasonal reference mean/bands and workload reporting. Local review precedes staging and daily integration. | Live layout; regional evolution pilot local |

## New exploration: interactive raster map page

**Production confirmed November 17, 2026.** The user accepted the full staging
daily run and final layout, then confirmed production promotion of
`1c23270adfe1f17e47ff7f0cb9a4519f20a87f56`. The November 15 three-product pilot
expanded to 39 Current Conditions choices, seven daily views over a retained
30-day window and 28 monthly choices. Linked selectors, native-cell point tables,
terrain/satellite/roads and full-screen viewing are live. Guidance is collapsed
below the map and the redundant monthly button is removed.

Daily/current refresh runs before unchanged-site detection. Monthly payloads
follow the verified accepted release and same-month revisions, with matching
verified-cache retention when numerical sources are incomplete. No matching
valid monthly release stops publication. Daily and site-only publishers share
this path, reuse unchanged preparation, validate assets before upload and prune
obsolete generated local viewer assets. Monthly request windows and statistical
methods are unchanged; the fixed October seed is no longer the automatic source.
See [workflow](interactive-map-staging.md).

Functional, source-cell, cache/failure, rendered and browser checks preceded
staging. The first subsequent scheduled production report and first new monthly
cycle still need observation. The original phone/throttled-network performance
targets below are not marked achieved by promotion. First/last freeze dates,
freeze-free season and snow remain separate possible extensions. The original
scope and pilot targets below are retained as history.

Requested November 8, 2026: explore a dedicated interactive map page where users
select existing map-data rasters, display them semi-transparently over a basemap,
zoom/pan and query pixel values. It must be fast and efficient within the current
project framework and complement Current Maps, Daily Explorer, Monthly Climate
and Station Conditions. Record this as feasibility work; preserve existing
commitments, the agreed climatology sequence and the spring 2027 heat deferral.
That original scope entry did not enable production behavior; the November 17
completion above supersedes the initial feasibility-only status.

### User experience and data meaning

Scope an initial single active raster with product/available-period selection,
opacity control, a matching legend, reset-to-region control and click/tap value
readout. Retain selected map extent when changing compatible layers. Show units,
data-through date, exact period, source, reference period and native resolution;
link to the corresponding existing product/methods page. Keep static maps for
quick comparisons and sharing, Daily Explorer for time-based browsing and
Station Conditions for observations at stations. Additional simultaneous layers,
animation, arbitrary calculations and full historical browsing need separate
scope after the basic interaction is proven.

Inventory retained numerical rasters for existing products first: published
plot PNGs alone cannot supply exact climate values. Query the source-grid cell,
not a color or a smoothed display value. Preserve missing/withheld-data masks,
supported precision and percentile/rank/SPI distinctions. Show categorical
labels separately from numerical values; zooming must not imply finer source
resolution. Validate map alignment/reprojection and queries at known cells,
grid edges and missing-data boundaries.

### Framework fit and performance assessment

Prefer a static Quarto/JavaScript page and the existing S3 publication workflow,
reusing the station map's Leaflet experience where suitable. Compare compact
regional raster delivery with transparent georeferenced display assets plus
numeric query data; assess tiled/overview GeoTIFF delivery only if measurements
justify it. A plotted PNG with axes/legend is not a georeferenced overlay.
Verify actual hosting support for range requests, cross-origin access and
browser caching where required. Select a production-appropriate basemap with
attribution and documented usage terms; retain clear behavior if it is unavailable.
Do not introduce a live R/Shiny service or browser-triggered climate downloads
as the default approach.

Lazy-load only the selected product/period, bound browser memory/cache growth
and reuse unchanged versioned assets. Rebuild only affected derivatives from
existing validated caches; do not duplicate source acquisition or publish the
entire history for one view. Measure cold/cached first display, layer switching,
pixel-query latency, pan/zoom responsiveness, transferred bytes, browser memory,
published storage and incremental build/upload time on desktop and mobile-class
devices. Use the agreed initial products and acceptance targets below; compare
queries against their numerical sources, then review the local pilot and cost
report before choosing architecture or expanding scope.
Monthly PRISM implementation files remain outside this roadmap task.

### Initial pilot scope and acceptance targets: agreed November 8, 2026

Use existing saved numerical rasters from the completed October 2026 release,
with one active layer at a time and the map position retained on layer changes.
Reuse cached products without new climate calculations or source downloads.

| Pilot product | Purpose | Pixel readout |
| --- | --- | --- |
| October 2026 precipitation total | Intuitive amounts, dry cells and spatial rainfall variation | Total inches; matching percentile if included |
| 12-month temperature ranking ending October 2026 | Ranked colors and distinct record categories | Mean temperature, percentile, rank and comparison-year count |
| SPI-12 ending October 2026 | Continuous negative/positive index values and withheld cells | SPI value, exact period and unavailable-data explanation |

These are acceptance targets to measure, not achieved performance results.

| Measure | Initial pilot target |
| --- | --- |
| First usable map, including first queryable layer | At most 3 seconds on desktop; 5 seconds on mobile |
| Switch to an uncached layer | At most 2 seconds |
| Switch back to a cached layer | At most 300 milliseconds |
| Click/tap value readout after the layer loads | At most 100 milliseconds |
| Opacity adjustment | Visible feedback within 100 milliseconds |
| Pan/zoom | Aim for 60 frames/second; sustain at least 30 on the mobile test device |
| Initial transfer, excluding basemap tiles | At most 2 MiB for the page, libraries and first layer |
| Additional product transfer | At most 1 MiB per selected product, including query fields |
| Added browser memory | At most 100 MiB, with no continuing growth after repeated switches |
| Unchanged publication run | Zero raster rebuilds/uploads; manifest checks at most 5 seconds |
| Changed three-layer release | Added preparation at most 30 seconds; published pilot assets at most 10 MiB |

Test on the laptop and a representative phone with empty and warm caches.
Include a reproducible simulated mobile connection of 10 Mbps and 100 ms
latency; record basemap traffic separately. Report slower results as well as
averages and distinguish map readiness from completion of background loading.

Correctness is a separate pass/fail requirement: sampled query values must
match saved source cells within stored precision, missing/withheld cells must
remain missing, record display codes must never be presented as percentiles,
and zooming must preserve alignment without implying finer source resolution.
The framework-fit decision requires the agreed performance and correctness
targets using the existing static website/publication workflow, browser-side
queries and no new live service. Test compact raster delivery first; introduce
tiles only if measurements justify the added work.

Snow SWE is a possible subsequent stress test for a different grid,
higher-resolution delivery and snow-specific masks, after the initial pilot
passes; it is outside this three-product increment. Existing implementation
priorities, the agreed climatology order and the spring 2027 heat deferral
remain unchanged. This entry authorizes the pilot scope for future work, not
implementation or production integration in this roadmap task.

## Station and regional climatology: agreed November 6, 2026

December 14 regional precipitation progression increment: build a local,
cache-only pilot for Arizona, New Mexico and the combined region. Include
water-year, cool-season and June 15–September 30 monsoon views, area-weighted
cumulative precipitation, a reference mean and middle-50% band from seasons
ending 1991–2020, date inspection and CSV/PNG exports. Preserve missing-day and
future-date distinctions and measure reusable regional summaries. This work
does not enable a daily component or publish to staging/production. See
[local pilot and review commands](regional-precipitation-progression.md).
The user accepted the isolated staging trial on December 14 and requested
standard Home and daily-workflow integration. Prepare a full staging daily
run with the cached current climate cutoff, reusable regional summaries,
source/rendered publication checks and success-only markers. The new opt-in
is enabled on staging only after all acceptance checks pass. Full daily
acceptance and production promotion remain pending. See
[daily integration and acceptance](regional-precipitation-daily.md).

Keep existing release/synopsis commitments and all four P2 projects ahead of
these additions, including Monthly PRISM, station seasonal precipitation
histories, recent-period weather means and historic seasonal snow anomalies.
Those prerequisites are now production-complete as of November 14; station
daily-chart and monthly-climatology increments below are also complete. The
regional climate-context page is the next recommended feature in this sequence.
Implement the additions in the order below, with heat metrics deferred until
spring 2027. This expands existing station-extremes, historical-time-series and
long-term PRISM ideas; it does not authorize changes to Monthly PRISM
implementation files in this roadmap conversation.

### 1. Station daily-chart normals and records

Confirmed live November 10, 2026, commit `9db345c182d98fa7fb30a962c6bbe85fb62253dc`.
Temperature charts show smoothed project-calculated 1991–2020 normals and earlier
calendar-date records, filled new/tied markers and daily comparison tables.
Precipitation shows observed/earlier-record tables and colored/striped record bars.
Historical standing is grouped with period extremes. Production publication passed
54 current and 352 historical maps.

Confirmed production November 12: one collapsed seasonal comparison
group opens both plots, with the methods note separately collapsed inside. Daily
precipitation and temperature selections are linked, including day buttons and
keyboard controls. A selected-station/period CSV includes observations, quality
labels, normals and earlier-record references from already loaded data. No new
source requests or scheduled calculation step is added by these interactions.

Implemented design: daily temperature charts include normal high/low lines,
earlier eligible calendar-date record values and new/tied markers, with compact
hover/readout details. Daily precipitation uses an earlier-record table and
colored/striped record bars; a background record curve was not added. The period
extremes remain distinct from calendar-date records. Normals are project-
calculated from 1991-2020; record references use eligible earlier station years,
with documented coverage, ties, leap-day and missing/flagged-value rules.
Accumulated precipitation reports are ineligible as individual daily records.
Fixed stations and ThreadEx histories keep their identities. The completed
monthly climatology section shares the cached-observation screening principles.

### Expanded Station Conditions summary periods: requested December 15, 2026

A colleague requested more timescales in the main Station Conditions summary
selector, which currently offers 7, 30 and 90 days, 6 months and 12 months.
This extends the station map and linked summaries; the existing selected-station
seasonal-history charts are already complete and remain a separate view.

Scope narrowed by the user December 15: retain the existing rolling periods
and add only two named presets:

- **Monsoon:** June 15–September 30, consistent with existing station seasonal
  histories and regional precipitation progression. During monsoon, summarize
  through the verified snapshot; otherwise use the most recent completed
  monsoon, clearly labeled with its year and actual dates.
- **Water year:** October 1–September 30, summarized from the October 1 that
  starts the verified snapshot's current water year through that snapshot.
  Label the unfinished period as water year to date.

Use the verified station snapshot to select the season and available endpoint,
rather than the wall-clock date. Show explicit start/end dates and day counts;
a completed monsoon ends September 30 even if the snapshot is later. Handle
October–December water-year naming correctly. Additional rolling intervals,
cool season, month-to-date and calendar-year-to-date presets are outside this
increment.

Apply the same selected interval to map colors/labels, the station table,
popups, selected-station summary metrics and CSV exports. Scope compatible
precipitation, temperature and departure/reference calculations; references
must match the observed interval, with supported samples shown and incomplete
coverage kept distinct from zero. Reuse cached station observations and
seasonal/reference catalogs, assess retained-history coverage and benchmark
all 62 stations before adding daily workload or new source requests. Any custom
start/end picker is a separate follow-up unless needed after preset review.

December 15 implementation increment: build an isolated cached-data local pilot
with the two presets and retained rolling options; validate endpoint consistency,
reference windows, leap days, coverage and selected-period exports. Measure the
added summary calculations across the 62 stations before staging. See
[local build, workload and review commands](station-summary-presets-pilot.md).
Local acceptance, staging and daily integration remain pending; standard station
controls and daily settings are not changed by this pilot.
Local evidence: November 3 cached snapshot, 62 stations, 434 rows, zero requests;
28 R assertions and three generated-browser/CSV checks passed, together with
248 independent new-preset metric checks and baseline/daily-detail comparisons.
Fresh added computation was 564.39 seconds on the laptop. This is not a VM
runtime estimate; review caching/reference reuse before enabling daily work.
December 15 reuse follow-up: separate historical indices from observed-period
summaries. Completed monsoon survives a later append; water year advances
without rebuilding references. The November 2 → November 3 cached benchmark
took 27.97 seconds for all 62 stations (all reference and monsoon entries reused),
with 9.48-second replay and zero requests. Outputs matched the original fresh
control, and 37 additional R assertions covered reuse, revisions, corrupt cache
fallback and full season/leap-boundary rows. The optimized preview retained all
434 rows and passed control/CSV checks. See
[reuse measurements and local commands](station-summary-presets-reuse.md).
Standard staging acceptance and daily integration remain pending.
The user subsequently accepted the local reuse preview and requested an
isolated staging trial with VM workload checks. Prepare it from the VM's own
station caches at the accepted cached station date, with no laptop cache
transfer or automatic daily opt-in. Staging acceptance and standard daily
integration remain pending. See
[staging commands and workload checks](station-summary-presets-staging.md).

The isolated staging trial is now visually accepted. VM cached measurements for
December 12 → December 13: initial seed 61.784 seconds, new day 16.550 seconds,
same-day replay 5.535 seconds. All phases made zero requests and matched fresh
controls exactly. The new-day phase reused all 62 references and completed
monsoon summaries; water-year summaries advanced to the new endpoint.
Standard integration is opt-in with `SWC_STATION_SUMMARY_PRESETS=true`: retain
the existing five-period calculation, add the two cached presets, include all
seven periods in publication screening, and preserve daily charts/exports,
monthly climatology and seasonal/history tools. Full staging acceptance and
production promotion remain pending. The staging runner enables the persistent
staging flag only after the complete daily release checks pass. See
[standard daily integration and workload checks](station-summary-presets-daily.md).

December 16 staging follow-up: the December 15 full daily cycle published 434
rows/62 stations with zero added requests and a 61.743-second cold reference
build. Browser checks then caught the history overlay replacing preset controls
and date-aware CSV/chart assets. Standard acceptance remains pending. Both
overlay paths now preserve presets, with stricter pre-upload browser checks and
a cached site-only recovery for the completed run; production is unchanged.

### 2. Monthly station climatology - complete; extensions remain scoped

Confirmed live November 12 after local and VM staging review. The collapsed
"Typical climate at this station" section supports 1991-2020 (default) and full
available cached station/ThreadEx history, with Jan-Dec / Oct-Sep ordering.
Precipitation requires complete calendar months; paired temperature months
require at least 95% valid days and no gap over two days. At least 20 eligible
years are required independently per month/variable. Actual leap-day reports
enter February; unfinished months and observations after the snapshot are
excluded. Unsupported results remain unavailable, and zero remains zero.

Precipitation uses a median mark, 25th-75th percentile box and actual min-max
whiskers, without a 1.5-IQR outlier rule. Temperature uses mean high/low lines,
IQR bands and lighter min-max envelopes for monthly means. Short hover labels
and linked month tables show values, extreme years, counts and eligible spans.
Selection persists when changing reference period or month ordering. These are
project-calculated references, not official NOAA normals. Temperature endpoints
describe monthly means; extrema always belong to the selected reference period.

Both periods are precomputed and cached at
`data/processed/acis-stations/monthly-climatology/`. Historical revisions or a
new completed month invalidate affected inputs; incomplete-current-month appends
do not. Standard station builds prepare these references automatically, with
no additional source requests. Publication checks require both datasets,
matching station/snapshot information, coverage, ordered ranges and linked
assets. No separate cron entry is needed. Monitor the next daily run for reuse.

Local refresh: `scripts/build-station-climatology-integration.R`; standard
preview: `scripts/serve-station-conditions-review.R`. The isolated pilot remains
available through `scripts/build-station-monthly-climatology-preview.R` and
`scripts/serve-station-monthly-climatology-preview.R`.

Remaining optional station-climatology extensions: full annual-cycle daily
normal high/low/mean curves, daily precipitation averages/record views, wet-day
frequency, typical wet-day amount, freeze frequency and first/last-freeze
distributions. These are distinct from the completed monthly section; scope
methods, coverage and cost before building. Growing-degree days need a defined
audience/method. Heat counts remain deferred until spring 2027.

### 3. Climate of the Region page — complete in production

The user confirmed successful production promotion on November 15, 2026,
after reviewing the local page and VM staging site. **The page and all 39 maps
are complete.** No further staging or promotion is pending for this increment.

The fixed 1991–2020 suite includes:

- Five precipitation-total maps and five mean-temperature maps: Annual and
  four calendar quarters (winter Jan-Mar, spring Apr-Jun, summer Jul-Sep,
  fall Oct-Dec).
- Four seasonal precipitation-share maps, using seasonal/annual reference
  means with matched complete support and a positive annual denominator.
- Twenty-five daily-derived maps: wet days (>=0.04 inch), pooled precipitation
  per wet day, heavy-precipitation days (>=1 inch), freeze nights (<=32 F) and
  hot days (>=90 F), each for Annual and the four quarters.

Precipitation, Temperature and Seasonal comparison tabs organize the page.
The shared period selection persists between topic tabs; Selected map / All
metrics views retain each topic's metric choice. Comparison shows four seasons
on a shared scale. The seasonal Total / Share of annual preference is preserved,
while Annual always displays totals. Notes are collapsed by default. Navigation
is below Historic Years and above About.

References require 30 complete periods separately by variable and period;
missing observations are not filled. Monthly temperatures use actual day counts
within each year/quarter and equal weighting among reference years. Wet-day
intensity pools wet-day precipitation and counts; zero wet days withhold
intensity while zero frequency counts remain valid. Thresholds, periods and
units are explicit; these are reference-climate grids, not current anomalies,
station records or local impact thresholds.

The production daily and site-only publishers restage and verify the portable
39-PNG release, validate rendered images/links and controls, and include all
39 maps in the stable catalog under `maps/latest/climate-region/`. Missing or
changed release files stop upload. The approximately 27 MiB bundle includes
source/method/checksum records; production does not need raw inputs, GeoTIFFs
or yearly calculation caches for publication. No new daily downloads or
climatology recalculation were introduced. The user confirmed the production
page after promotion; routine future-run monitoring continues.

Local verification included annual/seasonal independent comparisons, 99
calculation/layout assertions, exhaustive selector/event-wiring checks,
39-map rendered validation, portable archive round-trip verification and
publication/hotlink regression checks. Do not infer a new production runtime
benchmark from these local tests.

References: [page layout and local preview](climate-of-region-local-review.md),
[laptop/VM release commands](climate-of-region-staging.md),
[monthly reference methods](regional-climate-reference-pilot.md),
[daily reference methods](regional-daily-reference-pilot.md),
[stable image contract](map-hotlinks.md).

Optional future extensions remain separate: cool-season/monsoon regional
references, historical wettest/driest or warmest/coldest seasons, and daily
extreme distributions. Avoid duplicating annual precipitation references solely
to switch calendar-year/water-year labels: both complete cycles contain the same
twelve monthly normals. Monthly high/low temperatures are averages of daily
highs/lows and cannot establish daily records. The completed regional hot-day
reference maps do not enable the separately deferred station heat metrics.

### Deferred until spring 2027: station heat metrics

Revisit spring/summer station counts above thresholds such as 100°F and 110°F,
with station-appropriate choices and explicit greater-than versus at-or-above
definitions. Calculate departures from matching season-to-date counts in
1991–2020 with completeness guards. Complement the existing percentile-based
hot-day/warm-night indicators and reuse their screening where appropriate.
This is a deferred planning item, not an active implementation commitment.

## New exploration: Google Analytics

Requested November 1; tag `G-XS7RFBPW01` passed staging November 4, 2026
and is included in the confirmed November 8 production release. Collection
still awaits verification in GA4 Realtime. See
[Analytics setup and validation](site-analytics.md). Add Google Analytics
to understand which SW Climate Watch pages and tools are useful to visitors.
Start with page views and referral sources; separately choose a small set of
interaction events such as Explorer date/variable selection, station selection
and full-resolution map downloads. Confirm the property owner and measurement
ID, applicable University privacy/consent requirements, and treatment of local
previews, staging and developer traffic before implementation. Avoid sending
personal information in event parameters. Test collection and duplicate-event
handling before production activation, and preserve site responsiveness without
adding climate-data downloads or recurring R processing.

## New exploration: daily weather and circulation

See [daily weather and circulation scope](weather-circulation-scope.md).
**Status November 4, 2026:** the original two-map feasibility pilot has advanced
to the three-map production integration described above. See the scope and
[daily workflow](weather-circulation-daily-workflow.md) for measured costs,
source recovery, retained backfill and the opt-in release procedure.
Requested uses include precipitation occurrence/patterns/extremes, temperature
patterns/extremes, wind events, at least a 500-mb map, subtropical jet extension
and summer monsoon-high position. Reuse the existing precipitation/temperature
products instead of creating another competing observation stream by default.

Winter/summer and recent-date pilots have been reviewed, and CORe is the selected
source for the production daily weather maps. ERA5 remains a potential comparison
or historical-analysis source. IVT was deferred because of its daily overhead.
Weather climatology/anomalies and completed-year Explorer navigation remain
separate projects; this document does not enable production configuration.

### Recent-period mean weather and circulation maps

Requested November 2, 2026; **absolute 7-/30-day means and automatic retries are
complete and confirmed in production November 12**. Daily Explorer's Weather
period selector covers 500-mb heights, 250-mb vector-mean jet/flow and PWAT with
sea-level-pressure/terrain-screened 850-mb-flow overlays. Exact UTC averaging
dates, complete samples, native grids and clear separation from the daily
thumbnail grid are implemented. Means use cached numerical fields, not PNGs.
Pressure centers are calculated from the period mean rather than copied from
daily maps. See the production completion section above for retry behavior.

The remaining work in this entry is **anomaly-baseline feasibility**, not more
absolute-mean integration. It remains separate from current operations and is
not the next feature increment ahead of the existing snow commitment.

Anomalies need a separate, documented reference: assess the available CORe
record, a fixed climatological period, calendar matching/smoothing, leap days,
grid consistency and equal-length historical windows. Start by considering
500-mb height and PWAT departures; assess whether raw or standardized departures
are useful for each variable, with adequate sample support. Absolute heights
are not anomalies, and mean wind-speed anomalies differ from vector anomalies.
Keep ENSO/teleconnection interpretation descriptive unless separately validated.

If this deferred anomaly work is selected, start with baseline feasibility,
then a small winter/monsoon anomaly pilot. Benchmark one-time historical
downloads, reference storage and daily rendering/invalidation costs. Cache
reference products; do not add recurring historical baseline downloads to the
production job. Continue routine seasonal review of the live mean maps.
No new maps or daily processing are enabled by this entry.

## New exploration: archived forecast discussions

See [discussion archive scope](forecast-discussion-scope.md) for feasibility,
source links and separate scoping/implementation checklists. This future item
can proceed independently of circulation-map downloads. The original links-only
panel has been extended with the reviewed embedded reader. It uses explicit UTC issuance-day searches
with clear forecast-versus-observation labeling. Exact-issuance metadata and
optional SPC/report products remain separate follow-ups.

## New exploration: Station Conditions custom date periods

Requested October 25; implemented and confirmed in production November 22
after the November 21 workflow. Explore station history loads only the selected
station and requested annual files, with bounded plots, linked tables, CSVs and
coverage guards. Current conditions remains the default; custom dates are
independent. Automatic annual-cache updates add no observation requests.
Arbitrary custom-period ranks/anomalies remain outside the release; do not
precompute every possible date range. See [release evidence](station-history-daily.md).

## Longer-term scope additions: October 27, 2026

These entries began as future scoping. Monthly PRISM has since advanced to
production as recorded below; other extensions remain subject to their own
scope and review. Estimate source access, runtime, local/public storage and
browser costs before selecting another pilot.

### Monthly PRISM: long-term climate record

**Current status, November 8:** Monthly Climate and the revision-aware daily-runner
integration are confirmed live through October 2026. The latest navigation/About/
SPI-footer patch passed staging review; production completion is unconfirmed.
See the [current release review](#november-8-release-review) for production timing,
coverage, scheduling and remaining external-deliverable work. The dated pilot
and staging notes below preserve development history; their earlier “not enabled”
and “next integration” statements are superseded by this status.

November 6: the [monthly access/cache pilot](prism-monthly.md) is implemented
locally. The user has now verified all 4,746 inputs for January 1895-October
2026. The full-cache audit and first 12-month temperature-ranking pilot are
implemented for laptop testing; full-record results and the map await user
review. SPI validation and monthly scheduling remain separate from the live
daily workflow.

November 7 monthly temperature validation: independent daily-calendar expansion
and base-R ranks passed at eight grid locations for October 2026 and an October
1993 historical contrast (128 metric checks and 1,832 window comparisons; zero
failures). This validates local arithmetic using the same PRISM inputs, not the
underlying modeled temperatures against an external dataset. See the
[monthly guide](prism-monthly.md#independent-numerical-checks).

November 7 next local increment: 1-/3-/6-/12-month temperature and precipitation
ranking pilots share one cache audit, use per-product verified completion
markers, and write a local eight-map review gallery. Precipitation uses sums
and empirical zero/tie handling, not SPI. Full multi-period results await laptop
testing and user review; no scheduled update or publication is enabled. See
[multi-period testing](prism-monthly.md#multi-period-temperature-and-precipitation-ranking-review).

User-selected refinement: add distinct record-warm and record-wet categories
above the percentile classes, including tied maxima only with complete eligible
history at the cell. Incomplete-history cells retain supported percentiles;
constant/all-zero series are not highlighted as records. Scientific percentiles
remain separate from display codes. The next local gallery rebuild includes
these flags; production remains unchanged.

The symmetric record-cold/record-dry classes are also implemented for local
testing. Zero-total record-dry highlighting requires zero frequency <=2% across
the complete matching record; common-zero and constant histories retain their
ordinary percentile display. Tied/unique record flags and counts remain separate
from the scientific percentiles and from SPI development.

SPI-1/3/6/12 local pilots are implemented for laptop testing, using fixed
1895-2020 calendar-matched gamma-MLE fits with explicit zero mass and automatic
support/fit guards. Independent optimizer and zero-transform checks pass.
October 2026 SPI-1 smoke testing produced 47,056 valid cells and withheld 118
of the 47,174 currently valid padded-domain cells; remaining durations await
user review. Fit coefficients and successful map outputs are cached separately.
See [SPI testing and method choices](prism-monthly.md#spi-1-spi-3-spi-6-and-spi-12-local-pilots).
Calibration/fit-policy review and the external hotlink exports remain release
requirements; daily publishing and monthly scheduling are not enabled yet.

November 8: revision-aware monthly updater implemented for local testing.
Refresh the latest eight completed months during days 1–5, with explicit manual
catch-up, staged validation, resumable downloads, installation rollback and
per-cycle completion records. Rebuild only affected retained products and ensure
the latest twelve maps; reuse fixed SPI calibration fits for recent revisions.
Age-based stability is not source-confirmed final status. Next: run the local
revision test, review change/build reports, then integrate staging publication
and the monthly operational entry point. See the
[revision updater commands](prism-monthly.md#revision-aware-monthly-updater-local-testing).

November 8 local site review: Monthly Climate page added with temperature,
precipitation and SPI tabs and a shared 1-/3-/6-/12-month selector. Staging
verifies current source/policy fingerprints and copies a complete twelve-map
release. Rendered-page validation checks checksums, images, links and one
consistent ending month. Local October 2026 render passed 12/12 maps; selector
tests cover all twelve combinations. Next: user layout review, then daily-runner
integration, monthly cache transfer and VM staging. No deployment in this step.

Approved local groupings are now applied to the actual site for staging review:
temperature values/departures/ranks/freeze timing, precipitation totals/ranks/
dry spells/wet-day characteristics, and tabbed/grid Snow. Individual product URLs
remain, but the preview's Original individual pages navigation is excluded.
Monthly Climate remains above Historic Years. Generated navigation preserves
the new layout; grouped and monthly rendered-map checks now gate S3 sync.
See [staging preparation and VM commands](monthly-and-grouped-maps-staging.md).
The staging cache/SPI-fit transfer and page/layout trial are complete. The VM
verified 4,746 grids and four fits, built twelve maps in 162 seconds, and skipped
a repeated cycle with zero requests. The daily-runner hook is now implemented,
opt-in through `SWC_MONTHLY_MAPS=true`, with early-month retries, retained-release
fallback, overdue warnings and console/ntfy statistics. Offline integration
tests pass; the real-cache adapter check reused October maps without requests.
Next: enable the flag on staging and test its normal daily run, then transfer
the production seed and promote the tested integration. No second cron job is
needed. See [monthly daily integration](monthly-daily-integration.md).

Explore the monthly PRISM record proposed for **1895-present**, verifying the
actual available variables, resolution, geographic coverage and latest complete
month before adopting that period as a product label. Decide which maps benefit
from the longer record: candidates include monthly or seasonal precipitation
totals, mean temperatures, departures, rankings and percentiles. Monthly data
cannot supply daily extremes, freeze-night counts or daily spell metrics.

**Historic Years rebuild requested November 8, 2026:** prefer the monthly PRISM
dataset for completed seasonal and water-year precipitation totals, mean
temperatures, departures, rankings and SPI wherever the product can be derived
from complete monthly inputs. Reuse the monthly cache and methods to rebuild
these archive products and extend coverage toward 1895, subject to sufficient
comparison support and complete cross-year windows (the first full October–
September water year is WY1896). Decide explicitly whether historical rankings
use the full available record or only data available through that year, and
label the choice. Retain daily PRISM for extremes, freeze and spell metrics,
station observations for station histories, and SNODAS for snow; those products
cannot be reconstructed from monthly PRISM. Pilot comparable existing years
before replacing archive maps, document any method differences, then backfill
the longer record and validate the pages. This is scoped future work; no
historic maps are rebuilt in the current Monthly Climate release.

Plan a **once-monthly update**, separate from daily PRISM processing. Define the
release/completeness cutoff, preliminary-versus-final handling and a bounded
revision check; cache completed months and rebuild only affected products.
Choose reference periods and explain the difference between a fixed normal and
a full-period ranking. Pilot a small map set before attempting long-term
historical backfill.

**Scheduling requirement confirmed November 6, 2026:** the previous month's
monthly data become available during the first couple of days of the new month.
Schedule a bounded early-month availability/retry window (exact days to be
confirmed in the access pilot), rather than downloading or rebuilding monthly
products throughout the daily cycle. Record the last successfully completed
target month and skip subsequent scheduled attempts once it is complete.
Validate all required fields before advancing that marker; if inputs are not
ready, retain the previous verified maps and retry within the window. Report
an unresolved update at the end of the window. Include any bounded checks for
revisions to recent preliminary months in this same monthly run. Explicit
manual catch-up/rebuild commands may run outside the scheduled window.

**Specific deliverables requested November 2, 2026:** create a **12-month SPI
map** and a **12-month mean-temperature ranking map**, published as directly
hotlinkable images to support the
[Drought and Livestock Grazing dashboard](https://cales.arizona.edu/droughtandgrazing/dashboard.html).
The existing dashboard describes Arizona maps ending in the most recent full
month and updating at the beginning of each month. Scope Arizona-focused
exports for this use, alongside any broader SW Climate Watch versions; confirm
extent, dimensions and legend compatibility before replacing external links.

For SPI-12, validate a genuine standardized precipitation index using 12-month
accumulations, calendar-ending-month distributions, an explicit fitting/reference
period, zero-precipitation handling and adequate historical support. Coordinate
with the validated SPI workstream; a precipitation percentile or simple z-score
is not an interchangeable substitute. For temperature, define the rolling
12-month mean, month/day weighting, ranking direction, historical comparison
period, eligible windows, ties and categorical labels. Clearly distinguish
record rank, percentile and departure from normal.

Provide stable public HTTPS image URLs that retain their filenames as each new
month is published, plus dated archived images for provenance. Put the exact
12-month dates, source and reference/ranking period on each standalone image.
Verify direct embedding from the dashboard, image content type, cache refresh
behavior and replacement of the existing source attribution. Publish only after
all 12 monthly inputs qualify; retain the previous verified image if an update
fails. Define the monthly availability/revision policy rather than promising a
new image on the first day before inputs are ready. These are scoped
deliverables; no dashboard links or operational products are changed yet.

### Local storm reports and NWS watch/warning polygons

November 22 latest status: the storm-report daily staging trial and JSON-array
repair passed browser review. Production promotion and its first daily run are
in progress; await the production log/browser checks before marking complete.

#### Complementary impact data: agreed priorities

1. **NWS watches, warnings and advisories:** next source-assessment/pilot item.
   Aim to support all applicable AZ/NM hazard types available from the chosen
   archive, including heat, winter weather, wind/dust, fire weather and flooding,
   as well as convective hazards. Do not restrict the data model to storm-based
   warning polygons: many products apply to counties or forecast/fire zones.
2. **Streamflow and flood observations:** selected USGS gauges, historical daily
   percentiles and linked hydrographs; assess NOAA NWPS flood categories, crest
   histories and impact descriptions. Separate measured flows from forecasts.
3. **Wildfire and air quality:** incident locations/perimeters, followed by air
   quality observations and potentially smoke context. Preserve the geometry
   known on the selected date; do not attribute pollution to smoke without evidence.
4. **Drought impacts:** assess CMOR and related reporting access/coverage for
   monthly/seasonal narratives about water supplies, agriculture and ecosystems.
5. **Historical storm impacts:** assess NOAA Storm Events narratives and damage
   records for Historic Years/event context, separate from the recent report feed.

Use optional layers, brief hover previews, one pinned selection, linked tables
and summaries of features in view. Preserve source-specific timestamps and
coverage limitations. An alert area represents an issued hazard, not observed
damage, and a once-daily retrospective view is not a live warning service.

#### Broad NWS coverage and workload assessment

November 22 local pilot: [build, preview and assessment guide](nws-hazards-pilot.md).
November 23 local integration: [Daily Explorer review](nws-hazards-explorer.md)
adds both report and hazard timeline rows by default, shared date/region/window
controls and the linked hazard map/table. The guarded
[staging trial](nws-hazards-staging.md) passed VM review, with full
retained-date coverage and source/rendered validation.
The manual staging trial was accepted November 23: 82 Explorer dates, 2,070
hazard events and 891 reports passed source/rendered checks. The
[daily refresh integration](nws-hazards-daily.md), full staging daily run and
production promotion are complete and accepted at `9d3a191`. The November 23
production workflow exited 0 and source/rendered hazard checks passed. Bounded
requests, recent revisions, retries and explicit stale/unavailable states are
implemented. Explorer backfill is the next separately scoped increment.
Four regional comparison periods include all returned VTEC hazard types, storm
polygons and county/zone areas. The isolated viewer has linked selection/table,
date/window/region/type filters, lazy bundled geometry and workload CSVs. Source
coverage limits (including carry-in older than 30 days and non-VTEC products)
are explicit. Local review precedes staging or daily integration.

The desired scope includes all applicable watch/warning/advisory types, with
group/type filters for readability. This does not imply every NWS text product
is an alert or has geometry. Separately inventory statements, outlooks and text
products such as discussions or routine forecasts before claiming full coverage.
List unsupported product families and archive gaps explicitly.

Assess IEM's VTEC/WWA archive for history, including county/zone geometry, event
identifiers and updates/cancellations. The official NWS alerts API retains only
seven days of issued alerts, so it cannot alone support the Explorer archive.
References: [IEM archive interface](https://mesonet.agron.iastate.edu/request/gis/watchwarn.phtml),
[IEM VTEC dataset](https://mesonet3.agron.iastate.edu/info/datasets/vtec.html),
[NWS API](https://www.weather.gov/documentation/services-web-api).

Keep processing bounded: initial AZ/NM backfill as a separate task, incremental
recent refresh with retry/last-good handling, and carry-forward of long-lived
events issued before a selected window. Cache reusable county/zone boundaries
once, reference stable event IDs, preserve revision history, and avoid counting
one multi-zone or updated event as multiple hazards. Correctly clip effective
intervals at cancellations, expirations and selected-window boundaries.

Browser payloads should load only selected dates/types, with lightweight event
metadata and lazily fetched full text/geometry. Use validated display geometry
simplification while preserving authoritative geometry/zone references; assess
rendering choices on busy 7/30-day windows. Show events overlapping the chosen
window, with an optional issued-in-window view, rather than silently forcing
hazards into a rainfall accumulation timestamp.

Before daily integration, benchmark a quiet week, monsoon outbreak and broad
winter/fire-weather episode. Record download/compressed payload bytes, request
counts, cold versus reused processing time, rendered feature/vertex counts and
narrow-screen interaction. Actual timings and sizes remain unmeasured; no
performance promise is made yet. Broad coverage can remain available through
filters without drawing every overlapping polygon and revision simultaneously.

November 22 agreed next development item: begin with local storm reports in an
isolated Daily Explorer pilot, inspired by the WPC report viewer. The pilot
links event-date/region selection, hover/tap report text and a coupled table;
see [implementation and local review commands](storm-reports-pilot.md). Review
the pilot before staging or enabling daily updates. November 22 update: staging viewer review passed; daily refresh and retry integration is ready for a full staging daily run (see [daily guide](storm-reports-daily.md)). Warning polygons remain
outside this first increment. Performance profiling remains deferred as agreed.

Scope querying and displaying archived **local storm reports** and **NWS watch
and warning polygons** in Daily Explorer, seasonal summaries, or both. Identify
sources, archive depth, supported hazard types and spatial coverage first.
Decide whether to use map overlays, event lists, or linked detail views.

Distinguish reported impacts from issued hazards; a warning polygon is not an
observed impact footprint. Define report occurrence versus submission time and
polygon issuance, valid and expiration times, including updates/cancellations,
UTC/local-day boundaries, duplicates and multi-day events. For seasonal counts,
choose event/report/polygon counting rules and document reporting limitations.
Use incremental cached metadata and lazy-loaded regional geometry; preserve
explicit unavailable states and avoid downloading every archive on daily runs.

### Historic seasons: station observations and Daily Explorer maps

Decide what additional station and daily-map content should appear on each
historic-season page. Candidates include station seasonal totals/temperatures,
rankings and extremes with record/coverage context; selected notable-day maps;
and links to the corresponding station or Daily Explorer view.

Coordinate this with completed-year Explorer retention and navigation. Set
season/water-year definitions, station eligibility and completeness rules,
cross-year links, archive manifests and end-of-season completion checks.
Compare retaining existing daily maps, building selected events, and producing
complete daily collections before choosing storage and backfill policies.
Keep old seasons accessible without publishing full station histories or
automatically regenerating every historic day in the normal daily workflow.

### Hydrological data and gauge conditions

**Latest status — production complete November 29:** the user confirmed the
combined Streamflow/flood release and automatic daily updates look good on
production. Explorer section-jump navigation is included. The network remains
32 gauges, with 29 NOAA matches, 22 threshold sites and 18 impact sites; no
additional gauges were selected. The November 28 full staging run and source/
rendered checks passed before promotion. All pilot-only, pending-integration
and staging-pending descriptions below are historical development records,
superseded by this completion status. The next scheduled production run is a
monitoring check, not an unfinished promotion step. See
[production guide](streamflow-production.md).

November 28 combined-release preparation: the accepted 32-gauge flood context
is now integrated locally into the standard Explorer's one collapsed Streamflow
section and its daily workflow. The NOAA step uses one observed-status inventory
and at most five rotating reference requests under a shared 30-second source
budget. A live local run refreshed all 29 matched locations in one request and
5.3 seconds; bounded reference/failure tests, versioned assets across 25 views,
earlier-date suppression, archive unavailability and single-section browser
checks passed. The verified NOAA seed is about 61 KB; existing VM USGS caches
are reused. The full combined staging daily run and user review remain pending;
production has not changed. See [combined staging guide](streamflow-flood-daily.md).

November 28 flood-context pilot: local assessment of the reviewed 32-gauge USGS
network found 29 exact NOAA NWPS matches, 22 locations with usable flood
thresholds and 18 with impact descriptions. Initial reference download: 32
requests, 412 KB and 14.18 seconds; offline replay: zero requests and 0.97 seconds.
A separate one-request regional-status benchmark covered all 29 matched
locations in 3.70 seconds (284 KB), supporting a later batched-status strategy
with less frequent reference updates. The local viewer links gauge selection,
dated NOAA stage/discharge snapshots, threshold tables and potential-impact
descriptions to the existing daily USGS hydrographs. Stage and daily discharge
stay on separate displays; forecast statuses do not enter observed comparisons.
Missing/expired data, identity and unit guards are explicit. Local source,
browser and narrow-screen checks passed; user review is next. No flood-context
staging, production or daily integration has occurred. Accepted Streamflow and
navigation changes remain staged for promotion later. See
[assessment and local commands](streamflow-flood-context-pilot.md).

November 27 staging preparation: Streamflow and the Explorer jump navigation now
have a dedicated static staging-trial builder, guarded VM runner and verified
public-cache transfer (542 files, about 1.6 MB compressed). The local packaged
staging-path rehearsal passed for current conditions and archived pages. The VM
trial benchmarks a real incremental refresh, validates versioned assets and
both archive routes, and uploads only a separate review prefix. See the
[laptop and VM commands](streamflow-staging.md). VM trial/review and automatic
daily integration remain pending; production is unchanged.

November 27 local Explorer integration: a separate connected-Explorer preview
now includes a collapsed Streamflow section below the main map using the verified
32-gauge, 90-day snapshot, with a "View streamflow" shortcut and collapsed gauge table.
Shared date, single/7-/30-day controls and region filters recalculate dated gauge
values and categories; 90 days remains Streamflow-only. Selected gauges persist
across dates; linked inspection tables sit beside charts. Older dates are
explicitly unavailable, partial cached windows are labeled and displayed-window
CSVs exclude later observations. The local overlay reuses both archive releases
without copying them, with zero source requests. Model/payload checks and browser
interaction review passed. See [local commands and review scope](streamflow-explorer-local.md).
Staging packaging, VM timing and automatic daily integration remain pending.

November 27 expanded-network assessment: the local pilot now includes 32 strategic
gauges (16 AZ/16 NM), separate from the original 12-gauge preview. All 32 returned
usable observations; 30 meet historical-support checks. Santa Cruz at Tucson and
Animas below Aztec remain observations-only because the selected primary series
have fewer than 30 approved samples per calendar day. A real next-day incremental
update took 18.9 seconds, 32 requests and 248,827 response-body bytes, reusing all
metadata/statistics and refreshing only a 14-day revision window. Setup took 37.2
seconds with existing 12-gauge caches; an offline replay took 10.1 seconds with
zero requests. Checksum-verified state, full revision-window replacement and
explicit retained-data labels on failed requests are implemented locally. Review
the [expanded assessment and commands](streamflow-network-pilot.md) next; VM
benchmarking, slower metadata/statistics refresh policy and daily integration
remain pending. Production is unchanged.

November 27: the user selected a bounded AZ/NM streamflow pilot. A local-only
USGS API v1 assessment and viewer now use six gauges in each state with daily
mean discharge, linked map/table selection, 30-/90-day hydrographs, compact
daily inspection tables and CSVs. Full source inventories are restricted to
stream sites: 156 AZ/143 NM gauges reported within seven days of the November 26
cutoff (149/132 with numeric flow). These are source-snapshot counts, not a
guarantee of active or complete statewide coverage. All 12 configured gauges
built; verified cache reuse made zero requests. Current inputs comprise 38
response pages/about 0.93 MiB; browser initial assets are about 180 KiB and all
12 lazy-loaded hydrographs total about 147 KiB. R and JavaScript checks passed.
Source dates, provisional flags, gaps, zeros and freshness are explicit; no
historical-percentile or flood-category claims are made. See the
[pilot assessment and local commands](streamflow-pilot.md). Local user review
is next; no staging, production, browser USGS fetches or daily-runner change.

November 27 historical-context extension: USGS approved day-of-year statistics
were available for all 12 gauges, with 49–129 samples on the latest observation
day. The local viewer adds historical medians, 25th–75th and optional 10th–90th
bands, linked sample/threshold tables and daily percentile map categories.
At least 30 approved values are required for a calendar day; unsupported leap
days and other gaps are not substituted, and tied thresholds/zero flows are
explicit. Reference-year bounds are not supplied by this Statistics API and
are not inferred from metadata dates or labeled 1991–2020. Freshness remains
separate; no flood classification or seven-day percentile claim is made.
The extension downloaded 12 pages/about 1.29 MiB; verified-cache rebuilding
made zero additional requests. Local review and interpretation of regulation,
historical reference periods and a future refresh cadence remain next steps.

Explore a regional map of gauging-station conditions with station details,
time series and links to source records. First identify suitable providers,
regional station coverage, archive access, update latency and usage constraints.
Decide whether the first version shows discharge, stage, or both, and whether
historical support permits seasonal percentiles or other condition categories.

Define instantaneous versus daily-mean timing, units, reference/sample support,
provisional/revised observations, missing or stale gauges, and interpretation
at regulated or otherwise affected sites. Show explicit limitations rather than
treating unsupported comparisons as normal conditions. Benchmark a small
station network, incremental refreshes and cached/lazy-loaded browser payloads
before integrating it into the daily publisher or historic-season pages.

### December 9 request: recent-impact maps on Home

**Complete — production and scheduled daily updates verified December 14.**
The accepted release includes a compact Home Maps card linked to the shareable
full-resolution PNG, a trailing 30-day storm-report/wildfire summary, distinct
flash-flood/flood/rain colors, plain-language labels and compact summary tables.
The next scheduled publication passed with 358 reports and 22 discoveries
through December 13, zero additional requests and 3.197 seconds of preparation.
Source/rendered assets and cutoff alignment passed, together with synopsis,
42-gauge/flood, wildfire and both archive-year checks. Permanent automatic Home
updates are enabled on production. No additional special acceptance is pending.

Earlier local/staging checkpoints below are development history; this completion
supersedes their pending statuses. Additional hazard/Streamflow Home layers and
monthly/seasonal impact maps remain separate future work.

December 13 local increment: a cache-only seven-day map pilot is implemented
with two small maps and an alternative combined map with selectable layers,
storm-report type filtering, linked collapsed tables and source details, plus
wildfire size classes. Active/lower-report historical cases and a controlled
partial-coverage demonstration retain exact windows and missing-data caveats.
Input/output checksums, source/count replay and workload reports precede preview.
Local visual acceptance and any staging integration remain pending. Home and
daily processing are unchanged. See [local commands and scope](home-impact-maps-pilot.md).

December 13 static companion: at the user's request, the local pilot also
exports shareable PNG figures with two maps, summary tables within the image,
color/type and fire-size keys, explicit dates, coverage and source notes.
Packaged boundaries replace web tiles for these figures. Active, lower-report
and partial-coverage cases include summary CSV downloads and checksum/table
validation. Review the static layout locally before selecting a Home thumbnail,
stable map URL or daily-publication integration; none is enabled yet.

The user selected a trailing 30-day window for the static Home summary graphic.
The local static pilot now recomputes report/fire selections over all 30 days,
retains compact dates/coverage and source notes, and verifies complete cached
coverage for both historical examples. The seven-day interactive comparison
remains separate; no production or daily setting is changed.

Local legibility refinement: flash flood, flood and rainfall have distinct
colors, storm-report labels use plain language, and the wildfire summary has
three main rows plus conditional missing-data rows. A compact Home-layout
preview now shows readable counts alongside a smaller PNG thumbnail linked to
the full-resolution shareable figure, download and Explorer records. All three
historical examples retain coverage labels. Actual Home integration and
staging publication remain pending user review.

The user accepted the refined 30-day summary and compact Home preview locally
and selected isolated staging testing. A public-asset-only export, checksum and
commit-bound import, portable release tests and guarded upload script are ready.
No raw cache transfer, operational Home replacement or daily refresh is part
of the trial. Staging execution/visual acceptance remain pending. See the
[staging package instructions](home-impact-maps-pilot.md#isolated-staging-trial).

The user accepted the isolated trial on staging and selected standard Home and
daily-workflow integration. An opt-in stages the current trailing 30-day card
from verified operational report/wildfire caches at the climate cutoff, with
zero additional source requests. Content-addressed figure reuse, source/rendered
validation and success-only status recording are implemented. Offline and real
Quarto checks passed locally. The guarded full staging daily runner enables
permanent staging updates only after Home, synopsis, Streamflow, wildfire and
archive-retention checks pass. VM execution/visual acceptance and production
promotion remain pending. No new cache transfer is required. See
[standard daily workflow](home-impact-daily.md).

Explore compact summary maps of recent impacts for the Home page's current
conditions view. Start with local storm reports and recent wildfire incidents;
consider complementary NWS hazard coverage and unusually high/low Streamflow
where they provide useful context. This is future scoping work, not a change to
the accepted production synopsis or daily workflow.

- Compare rolling seven-day and 30-day windows, with an explicit cutoff and
  reporting interval. Link the overview to matching Daily Explorer dates,
  filters and supporting records where supported.
- Review separate small maps versus selectable layers so overlapping sources
  remain readable. Show a few useful counts, a clear legend and coverage status.
- For storm reports, preserve report types and dates; distinguish report counts
  from unique storms. For fires, distinguish discovery during the window from
  ongoing/out status, show reported size and type, and avoid implying latest
  acreage is area burned during the selected window.
- Treat warnings as issued hazards and flow percentiles as gauge conditions;
  neither establishes observed damage. Keep missing coverage distinct from zero.
- Build active, quiet and partial-coverage local examples from validated caches.
  Benchmark preparation and browser loading before adding any publication work;
  reuse existing daily inputs and avoid duplicate downloads.

Coordinate this Home-page overview with the longer-period mapping work below
and the synopsis evidence links. Select the first products and layout after
local review.

### December 5 request: monthly and seasonal impact summary maps

Develop maps that summarize the Daily Explorer's event and impact sources over
useful longer periods. Start by scoping completed calendar months and the site's
established seasonal windows; consider rolling 7-/30-day, water-year-to-date and
named-event periods where they answer a useful question. Final periods and map
products remain to be selected after a local pilot, rather than generating every
possible source/period combination.

Candidate first products include:

- **Storm reports:** period-wide report locations with type filters, linked
  report details/table and counts by type. Explore readable clustering or
  regional count summaries and reported rainfall, hail and wind maxima with
  compatible units/accumulation periods. Reporting density is not a measure of
  event severity or a complete inventory of impacts; distinguish reports from
  unique storms and deduplicate source revisions.
- **NWS hazards:** unique issued events, affected areas and/or duration by type
  as complementary context. Avoid counting polygon revisions as independent
  events or presenting warning coverage as observed impacts.
- **Streamflow/flood context:** gauge-level summaries of supported high/low-flow
  days, unusual periods and available dated threshold exceedances. Preserve
  eligible-day coverage and distinguish daily-mean discharge from instantaneous
  peaks and stage thresholds.
- **Wildfires:** fires newly reported during the period, recorded status and
  reported incident sizes, with wildfire/prescribed-fire distinctions. Latest
  incident acreage/footprints must not be labeled area burned during a month or
  season without suitable time-specific evidence.

Begin with a cached local storm-report summary map for a representative active
month and season, plus a quiet-period/partial-coverage example. Review readability,
period definitions, type counts, impact wording and workload before expanding
to other sources. Reuse existing validated data; retain source-specific reporting
windows, coverage and revision status. Cache completed-period products and update
them when relevant inputs change, keeping added daily work bounded.

Consider links from Monthly Climate, Historic Years, the Daily Explorer and the
enhanced synopsis after layout review. This request adds future scoping work;
it does not change current maps, daily processing or publication. It complements
the [synopsis enhancement](#december-5-request-daily-explorer-extremes-and-impacts)
and does not reopen the broader named-event reconstruction deferred below.

### Event summaries connecting weather, precipitation and impacts

**Status: deferred by user request, October 27, 2026.** Preserve these ideas for
a later scoping session; no prototype or daily-publisher integration is planned
in the current work.

Scoping reference: [CW3E event summary, October 21-23, 2026](https://cw3e.ucsd.edu/cw3e-event-summary-21-23-october-2026/),
reviewed October 27. Its embedded figures connect 500-hPa evolution and moisture
transport with Stage IV event precipitation, precipitation as a fraction of
normal water-year precipitation, WPC rainfall reports, archived WPC/SPC outlooks,
NWS hazards and local storm reports, gauge flood categories/hydrographs, and
documented impacts. These are complementary sources with different reporting
and accumulation windows, not interchangeable observations.

Candidate bounded first prototype: select one completed Southwest event and
assemble a linked event view from existing caches, outside the daily publisher.

Preferred eventual placement is an optional **Event summary** view within Daily
Explorer, preserving existing single-day and 7-/30-day navigation. Begin with
prebuilt named events whose dates are explicitly configured, with shareable
links from historic-season pages. The browser selects among existing products;
the static site cannot run R to calculate a new map for arbitrary selected dates.
Cache completed-event outputs and invalidate them when relevant inputs or
calculation/rendering settings change, rather than rebuilding all events daily.

Keep unrestricted start/end-date summaries as a separate feasibility question:
browser calculation would require publishing compact numeric daily grids
(existing PNGs cannot be summed), with payload and responsiveness benchmarks.
An on-demand calculation service is another option but adds server operations
beyond the current static-site design. Neither option is selected for development.

1. Event-total PRISM precipitation, daily progression, station totals, and
   contribution to water-year-to-date precipitation. Separately consider event
   precipitation divided by the full normal water-year total; label this
   denominator explicitly, since it is not percent of normal for the event.
2. Link the same dates to existing 500-mb, jet and PWAT/low-level-flow maps and
   archived discussions. Daily means explain broad evolution; selected subdaily
   analyses could be a later event-only option. PWAT and 850-mb winds do not
   constitute IVT or establish an atmospheric-river classification.
3. Add event station rankings only with matched-duration/calendar definitions,
   completeness and reference/sample support. Keep rainfall rarity separate
   from fraction of annual normal and from hydrologic impact.
4. Scope a small gauge network with observed hydrographs, event peaks and
   supported flood categories, reusing the hydrology workstream. Preserve
   missing/provisional/beyond-measurement-range cautions; avoid automatic
   record claims without verified historical support.
5. Coordinate event overlays for local storm reports and issued hazard polygons
   with their existing scope. Archived WPC excessive-rainfall and SPC convective
   outlooks are optional forecast-context links, clearly separated from what
   actually occurred. Curated impact/source links can supplement automated maps.

First decisions: event dates and reporting-day conventions; fixed versus
user-selected windows; AZ/NM versus a broader Four Corners context; station and
basin summaries; ranking/reference definitions; and persistent event URLs linked
from Daily Explorer and historic seasons. Benchmark cached event sums and
payloads before integration. Stage IV/MRMS, IVT/AR diagnostics, subdaily radar
and storm animations require separate source/cost assessment; they are not
added to the routine daily downloads by this scoping entry. Existing IVT
deferral remains in effect. No new operational product is enabled here.

## Additional precipitation evolution and historical-context scope: November 1, 2026

Status November 4: cumulative station plots are live; historical-total time
series are implemented locally after Analytics; historical threshold odds remain scoping only. They connect current accumulation, historical variability
and the range of possible end-of-year outcomes.

### Station cumulative daily water-year precipitation

Implemented and live November 4; the following requirements record the design.
The interactive plot in Station Conditions/Station Explorer begins
October 1 and accumulating through the latest usable observation date. Show the
current water year against supported climatological lines (mean and/or median,
with optional historical percentile bands) and a small selection of previous
water years. Hover should show date, accumulated inches and comparison values;
allow selection of prior years without loading every full station history.

Decide which climatological lines are most useful, the reference period and
minimum sample support at each date, and whether to highlight the preceding
year, wettest/driest complete years or user-selected years. Compute a median
cumulative curve from historical cumulative totals, not by summing daily medians.
Match October-September dates consistently and define February 29 handling.
Missing/flagged precipitation must not become zero: distinguish incomplete
observed subtotals from complete totals and withhold unsupported comparisons,
consistent with existing station symbols and notes. Preserve ThreadEx/component
record distinctions and station-specific reference coverage.

Reuse cached ACIS daily histories and revision checks. Cache reference curves
and completed-year summaries; increment or revise the current-year curve only
when its inputs change. Benchmark a station-detail prototype and compact
lazy-loaded numeric series before enabling it across the network.

### Historical seasonal and water-year precipitation time series

The first water-year-total increment is implemented locally November 4. The
following scope includes later seasonal and regional extensions. Build
interactive historical-total plots inspired by Westwide Drought Tracker:
one seasonal or water-year total per year, with a normal line, optional departure
or percent-of-normal view, hover values, and a clearly marked current incomplete
season. Begin with station precipitation; separately decide which regional,
basin or PRISM grid summaries belong on map-detail and historic-season pages.

Define selectable seasons (including cool season and monsoon), year labels,
cross-calendar-year boundaries, comparison baseline and units. Show record span,
eligible-year counts and missing-year gaps; keep current season-to-date values
distinct from complete historical totals. If partial-season comparisons are
offered, compare matching dates in prior years. Treat trend fitting as a separate
choice with record/homogeneity limitations, not a default feature.

Precompute small seasonal/annual summary tables from existing station caches
and supported PRISM archives; refresh only affected years. Coordinate longer
regional records with the proposed monthly PRISM workstream rather than
expanding daily downloads back to 1895. Benchmark cached generation, browser
payloads and interaction costs before choosing the initial geographic scope.

### Historical odds of reaching water-year precipitation thresholds

Reference: [CW3E odds of normal water-year precipitation](https://cw3e.ucsd.edu/odds-of-normal-water-year-precipitation/),
methodology reviewed November 1, 2026. CW3E describes combining precipitation
already observed with historical remaining-season totals, then counting how
often the resulting full-year total reaches a target. Its published example
uses a WY1948-2017 sample and a 1981-2010 normal; choose and label our own
supported sample and baseline rather than copying those periods.

Candidate targets include 75%, 100%, 125% and 150% of full water-year mean
precipitation, with other fractions or fixed amounts considered later. Decide
whether the event is strictly above or at least the threshold; an above-average
total is not the same as an above-median total. The denominator is the full
water-year normal, not normal-to-date. Separately consider final-total quantile
or exceedance ranges as a companion to threshold probabilities.

Start with one station or small regional pilot: add the current observed total
to each eligible historical remainder after the same cutoff date and calculate
the fraction meeting each threshold. These are historical/climatological odds,
not a dynamical forecast, and they do not automatically incorporate ENSO or
forecast rainfall. Test the assumption that the remaining-season distribution
can be used regardless of rainfall already received, specifically for Southwest
cool-season/monsoon regimes; CW3E's reported California tests cannot establish
that assumption for Arizona and New Mexico. Any conditional analog/ENSO variant
needs separate sample-size and out-of-sample validation.

Define complete historical seasons, missing-data guards, sample counts,
finite-sample uncertainty, ties, and treatment of an already-reached target.
Use held-out historical years to assess reliability and baseline sensitivity;
avoid presenting an empirical zero frequency as physical impossibility.
Cache historical remainder distributions at agreed monthly or daily cutoffs;
update current totals from existing inputs. A monthly/month-end prototype is
the bounded starting option. Assess daily incremental updates, gridded maps
versus station/regional cards, reference-cache size and runtime before adding
these products to the operational daily cycle.

## New exploration: conditions synopsis and daily change summary

**November 9 status:** the deterministic template and its regional snow/evidence
follow-up are confirmed live. Earlier local-pilot and first-task descriptions
below are development history, not instructions to restart implementation.
The current scope includes supported seasonal snow context and direct dated
evidence for quantitative selected bullets. AI synthesis remains deferred.

### December 5 request: Daily Explorer extremes and impacts

**Complete — production and scheduled daily updates verified December 12.**
The user accepted production after staging review and confirmed the next
scheduled publication: PUBLISHED December 12, data through December 11, READY
impact coverage, four saved editions, zero additional requests and 1.374 seconds
of impact preparation. Dated source/rendered evidence and success-only history
checks passed. The accepted release includes explicit UTC summary windows,
storm-report event timestamps, wildfire discovery dates, a separate Streamflow
daily-mean date and the Windows preview encoding correction. Production history
accumulates actual successful editions, up to seven calendar dates; laptop
reconstructions remain separate. No special acceptance run remains outstanding.

The development checkpoints below describe earlier stages and their then-pending
work; this completion supersedes those pending statuses.

December 8 local increment: a standalone cached evidence/template pilot now
compares an active seven-day storm-report window with a lower-report winter
window. It selects at most three attributed highlights, retains unselected
candidates and formatted supporting tables, and shows report/hazard coverage,
eligible endpoint/gauge-day flow populations and dated wildfire snapshots.
Input/output checksums and fact/selection replay precede local preview. No new
source requests, live synopsis changes, daily dependencies or publication are
enabled. User layout/wording review and staging integration remain pending.
See [local build, validation and preview](conditions-synopsis-impacts-pilot.md).

The user accepted that evidence pilot locally. The next local review now adds
its highlights to a separate copy of the existing climate synopsis, preserving
precipitation/temperature/water-year sections and snow guidance. Matching-cutoff
pages retain the climate-only baseline and supporting evidence; an additional
latest cached climate snapshot allows snow-season review with explicit shorter
impact coverage. No staging, live synopsis or daily-workflow change is enabled.
See [combined local preview](conditions-synopsis-impacts-integration.md).

The user accepted the combined layout and requested links to the last seven
daily synopses. The local preview now saves self-contained dated reconstructions
with support/evidence copies, verifies and reuses them on later builds, and
shows seven consecutive data dates with explicit gaps. Saved local history is
not relabelled as previously published output. Staging integration must retain
actual daily snapshots after successful publication, recording both publication
date and data cutoff; that operational wiring remains unimplemented.

The user accepted the local history and selected an isolated staging trial.
A portable browser bundle, checksum/type/path-verified import and guarded
staging-only upload are prepared. The trial reuses the accepted laptop dates
and evidence without transferring operational source caches or rebuilding on
the VM. Standard synopsis, automatic history capture and production remain
unchanged; VM visual acceptance is pending. See
[staging commands and transfer files](conditions-synopsis-impacts-staging.md).

The user accepted the isolated staging trial and selected standard synopsis and
daily-workflow integration. The new opt-in reads current operational caches,
keeps partial-source notices, validates source/rendered dated support and saves
history only after successful publication. A guarded full staging daily test
also checks expanded42, Wildfire and both archive years before enabling the flag
in staging.env. No additional cache transfer or production flag change is part
of this increment. Actual published history starts with the first successful
enabled run; local reconstructions remain separate. See
[full staging daily commands](conditions-synopsis-impacts-daily.md).

Repository checkpoint: PR #2 merged into `main` at `4efcdab`; the laptop is
aligned and unfinished earlier work is preserved in a stash. This merge did not
change the VM checkouts or production settings. The closed efficiency effort,
deferred IVT experiment and paused cleanup remain separate from this pilot.

Enhance the synopsis by drawing on the newer Daily Explorer sources, connecting
notable weather/climate extremes with documented impacts and directing readers
to the supporting maps, reports, gauges and incidents. This agreed scope is now
implemented and accepted as recorded above; the candidate discussion below is
retained as design history. Recent-impact Home maps and monthly/seasonal summary
maps remain separate future work.

Candidate evidence to scope:

- **Local storm reports:** notable reported rainfall, hail and wind magnitudes,
  flash flooding and other explicitly documented impacts. Attribute reports and
  distinguish report counts from unique storms or affected locations.
- **NWS watches, warnings and advisories:** significant issued hazards that
  provide context for observed conditions. An issued hazard is not evidence
  that an impact occurred; describe any impact text as potential/forecast unless
  the source explicitly documents an observation.
- **Streamflow and flood context:** supported unusually high or low flow,
  calendar-day historical categories and dated NOAA threshold information.
  Identify the observation period, eligible-gauge coverage and any relevant
  regulation/diversion context. Do not compare daily-mean discharge with stage
  thresholds or equate a threshold exceedance with documented flood damage.
- **Wildfire events:** newly reported fires, recorded ongoing/out status and
  notable reported incident sizes, distinguishing wildfire and prescribed fire.
  Latest archived acreage/footprints are not daily burned area or verified
  growth within the synopsis window.

Reuse the already validated daily releases and existing seven-day/recent-period
synopsis anchors. Preserve source-specific UTC/precipitation reporting windows,
data-through dates, missing/partial coverage and revision status. Select a small
number of salient, geographically useful highlights rather than repeat every
Explorer count; quiet periods need no forced impact narrative. Link each claim
to supported Explorer dates/details or the issuing source without inventing
unsupported deep-link controls or inferring causation from co-occurrence.

Start with a local evidence/template pilot using cached examples from active and
quiet periods. Review wording, salience, source attribution, date alignment and
incremental workload before staging or production integration. The existing
template remains the baseline and AI remains deferred. This enhancement does
not reopen the closed update-cycle efficiency assessment.

**Active decision, November 5:** move forward with the template synopsis.
AI interpretation and an unlisted daily AI review page are deferred. The optional
API approaches below remain historical scoping notes, not scheduled work.

The [first-increment scope](conditions-synopsis-scope.md) now specifies the
evidence inventory, candidate thresholds, change accounting, local template/API
comparison and performance/release gates. It is the implementation-scoping
reference; the following preserves the broader intent of the request.

Seasonal behavior is part of the first-increment acceptance criteria: winter
snow storage/deficits, spring snow loss and transition, summer localized rain
and heat, and fall first freezes/snow plus the water-year reset. Configurable
editorial priorities retain common 30-day/water-year anchors and source quality
guards. Review representative seasonal examples and boundary behavior; calendar
changes alone must not create climate-change claims. See the scope's seasonal
priorities and transitions section.

November 4 local increment: `scripts/build-conditions-synopsis-evidence.R`
now inventories five cached PRISM grids (39 regional facts), strictly matched
station observations and snow pair/checksum availability. The local
`scripts/build-conditions-synopsis-draft.R` adds a linked HTML/Markdown template
with up to two screened station extremes, selected by seasonal priority and
complementary geography/metric family. Temperature and freeze departures are
included alongside daily/three-day rainfall. Local wording/seasonal review,
regional snow interpretation, published-snapshot change accounting and
publication integration remain pending; historical extreme ranks and hot/warm
threshold-count highlights remain separate adapters. These scripts write only
diagnostic review artifacts and make no requests or publication changes.

The subsequent local increment leads with seven-day conditions, then 30-day and
water-year context as bullets. Cached daily grids supply recent rainfall,
temperature and notable-day coverage; matching seven-day station details supply
extremes. Freeze-night departures remain seasonal. A separate local-preview
history exercises event novelty, stable reruns, supported material changes and
quiet-day wording without advancing a published snapshot. Production comparison
hooks, regional snow interpretation and seasonal review are still pending.

The next local refinement adds readable narrative dates and direct station
extreme ranks/anomalies from complete matching windows in the cached full
record. Focus now responds to rainfall, heat/cold, mixed and quieter-week
signals; unusual dry spells and seasonal departures provide longer-term
fallbacks. New-date historical processing took about one minute on the laptop,
while unchanged cached previews took about 4–5 seconds. Benchmark on the VM
before enabling a daily dependency. No new downloads or impact claims are made.

Requested November 4, 2026 while the production release was running. Planning
only: no new page, API request or daily-workflow dependency is enabled here.
Consider a Home **Maps / Synopsis** tab, with a directly linkable synopsis page
for sharing and accessibility. Keep the map dashboard as the initial view until
a local layout trial is approved. The synopsis should help visitors interpret
conditions and find the relevant maps, stations and Explorer dates.

### Content and evidence

- **Past 30 days:** rainfall amount/coverage, dry/wet percentile-area patterns,
  temperature departures and supported notable days. Identify spatial contrasts
  across AZ/NM, not just a combined regional mean. Reuse existing regional
  summaries and add only a small agreed set of cached state/subregional metrics.
- **Water year to date:** precipitation totals and supported comparisons,
  station accumulation and freeze-night context, plus seasonal snow storage
  and seven-day change when meaningful. Retain each variable's actual period,
  baseline, geographic coverage, units and data-through date.
- **What changed:** a short, prioritized set of changes since the **last
  successfully published** evidence snapshot. Distinguish newly observed days,
  revisions to older source data, rolling-window days entering/leaving, and
  actual condition changes. A failed publish must not advance this comparison
  anchor; a rerun with identical facts should not claim a new event.
- **Notable observations and where to look:** eligible station extremes,
  changes in spatial coverage or large supported departures, with links to
  existing product pages, station views, Explorer dates and discussions where
  valid links are available. Scope new deep-link support if necessary rather
  than inventing selector URLs that the tools do not support.

Build a compact, versioned numeric evidence file after data validation. Each
fact needs an ID, source/product, period/end date, geography, reference/sample
support, quality status and approved link. Apply explicit, configurable
thresholds for salience, geographic extent and publication-to-publication
change. Favor a small number of meaningful highlights; do not manufacture a
daily narrative change from unchanged data or noisy single-pixel maxima.
Avoid double-counting overlapping ThreadEx and fixed-station records as
independent evidence. Incomplete station precipitation remains a lower bound;
unsupported comparisons and low-median snow ratios remain withheld.

CORe circulation/PWAT may provide descriptive context, but absolute height or
moisture maps cannot support an anomaly claim without a validated baseline.
Weather UTC means, PRISM reporting days, SNODAS snapshots and station dates
are not interchangeable. Attribute any discussion-based interpretation to
its dated NWS/WPC source. Do not infer ENSO causation, flood impacts or drought
classification from spatial coincidence or a single index value.

### Rendering options and proposed sequence

1. **Template baseline:** generate concise linked sentences from validated
   evidence and deterministic highlight rules. This is reproducible, requires
   no AI calls, and provides an operational fallback. The page remains static
   HTML published to S3 even though its content is regenerated daily.
2. **Optional AI-assisted synthesis:** send the compact curated evidence, not
   whole rasters, full histories or screenshots, to the OpenAI API. Request a
   short structured response containing a headline, period summaries,
   change highlights, limitations and supporting fact IDs. Let local code
   supply numeric values, dates and approved links where practical. Test
   whether this improves synthesis and explanation enough to justify it.
3. **Validation and release:** check returned structure, fact references,
   dates/numbers/units and unsupported-record/causal wording. Structured
   Outputs constrains response shape, not scientific accuracy. Compare
   template and AI drafts on wet/dry/mixed periods, sparse or lagged data,
   early water year, source revisions and unchanged reruns before release.
   Require evidence checks; do not assume automated prose validation can
   establish every interpretive claim.

Cache the evidence and generated text by input/prompt/model version. Reuse
unchanged results and regenerate only after materially changed approved facts;
benchmark evidence extraction separately from API latency and cost. Use a
bounded timeout/retry and output-length limit. API failure or invalid output
must fall back to the current deterministic summary without blocking map/site
publication. Any retained older narrative must be visibly dated and cannot
appear to describe new inputs. Keep API credentials on the VM, record usage
and generation metadata, and label AI-assisted prose if that option is adopted.

First bounded task: agree the evidence fields and 5–10 highlight rules, then
produce a local template-based synopsis for several cached dates. Review that
before selecting a model, acquiring credentials or enabling external calls.
Model choice, actual daily cost, account settings and latency remain to be
measured; no API budget or pricing estimate is assumed in this scope.

References for the optional API route: official OpenAI
[Structured Outputs](https://developers.openai.com/api/docs/guides/structured-outputs)
and [production guidance](https://developers.openai.com/api/docs/guides/production-best-practices).

## Daily Explorer backfill scope

Agreed November 23: scope backfill after completing daily hazard integration.
Do not start historical downloads/builds as part of this planning update.

### Coverage and products

Target two completed water years, WY2025 and WY2026, plus current WY2027:
October 1, 2024 onward through the latest verified date for each source. Retain
September 2024 as an input buffer for boundary-crossing report windows and
rolling weather means. Source-specific latest dates may differ; do not imply
all layers share the PRISM cutoff. Older years remain a later decision.

| Source | Initial backfill content | Coverage and reuse rules |
| --- | --- | --- |
| PRISM daily | Seven existing daily views: precipitation total; maximum, minimum and mean temperature values/departures; existing regional timeline metrics | Inventory existing daily grids and reference caches first. Verify matching complete inputs; preserve current reference methods and missing-data guards. No new ranking/anomaly definitions. |
| CORe weather | Existing daily 500-mb heights, 250-mb jet/flow and PWAT maps; their trailing 7-/30-day means and current overlays | Verify archive availability/field coverage and required preceding dates. Build means only from complete windows; retain exact endpoints and overlay screening. Existing recent-only endpoint/batch limits need a separate bounded historical path. |
| Local storm reports | Existing interactive map/table, counts, type filters and Reports in view | AZ/NM archive; UTC and noon-UTC timing with preceding-day support. Preserve successful empty responses, unavailable/stale distinctions, source links and report-versus-storm caveats. |
| NWS hazards | Existing VTEC map/table, structured details, source links and unique-event timeline | Preserve polygon/zone handling, lifecycle and carry-in caveats; partition and deduplicate by event ID across boundaries. Do not label issued hazards as observed impacts or claim complete non-VTEC coverage. |

This increment does not create historical daily Snow viewer snapshots, extend
station observations, rebuild Monthly Climate or add forecast/reanalysis
products. Historic Years seasonal maps remain available independently; add
context links after the daily archive is accepted rather than replacing them.

### Navigation and retention design

Keep one Daily Explorer with a water-year selector, then month/date navigation;
default to the latest current-year date. Retain shared date, region, map-view
and event-timing controls. Fetch only the selected year's/month's metadata and
needed maps/geometry. Keep a small archive index instead of loading every
year's events and geometry on entry. Direct dated links should reopen the
same selection. Boundary windows must resolve the preceding partition, with
explicit partial/unavailable status when supporting data are missing.

The existing site adapter defaults to current water year plus September and
prunes PNGs outside its selected manifest. Reports/hazards enforce roughly
400-day bounds; weather means also use bounded recent endpoints. Therefore
archive-aware staging and validation must precede bulk backfill. Preserve
those safety bounds for individual jobs/partitions; do not simply increase
them and build one multi-year browser payload. Define which paths are owned
by the current-year updater and which completed-year releases it must retain.

### Work sequence and acceptance

1. **Read-only inventory and plan.** List source coverage, cache reuse, missing
   inputs, reference availability and expected requests by month/source on the
   laptop and VM. Record free disk and existing map sizes; no downloads yet.
   The first [inventory script](../scripts/inventory-daily-explorer-backfill.R)
   writes `dates.csv`, `months.csv` and `references.csv` under
   `data/diagnostics/daily-explorer-backfill-inventory/`. It checks PRISM layer
   headers, four core CORe field checksums/indexes, normalized report digests
   and raw hazard ZIP digests. Overlay/surface-screening inputs, rendered
   assets and request/storage budgets remain separate audits.
   The November 23 laptop run covers cached inputs through November 3:
   July 2025 has all 31 days of the three PRISM inputs; all six temperature
   reference files are present.
   The VM inventory is now complete through November 22: all 813 input dates
   (September 2024 buffer plus 783 target dates) have all three PRISM input
   layer headers, with zero missing day-inputs. This is not a pixel-value or
   complete publication-readiness audit. Four core CORe fields are verified
   for 82 dates (September/October 2026 plus 21 November dates); four November
   day-fields remain uncached. Normalized reports and issued-hazard source
   ZIPs cover 84 dates from August 31, 2026 onward. Earlier weather/report/
   hazard inputs are not in these audited caches; this does not establish
   remote archive unavailability. VM /home has 165 GB available of 300 GB
   (46% used), sufficient to begin the bounded pilot; full archive storage
   still needs measurement. July 2025 needs no additional PRISM day-inputs,
   but all 124 core CORe day-fields and that month's reports/hazard archives
   need sourcing, plus preceding-window and overlay/screening support.
2. **Archive manifest/retention pilot.** Prepare isolated water-year/month
   manifests and navigation. Prove a normal daily/site-only publication cannot
   remove completed-year assets. Keep the live Explorer unchanged.
   The [local PRISM-only pilot](daily-explorer-archive-pilot.md) is implemented
   for review with bounded July, water-year-boundary and recent sample dates.
   It separates `archive/WY<year>/` from updater-owned `current/`, loads month
   partitions on demand and rehearses the real current-map pruning adapter
   in an isolated sandbox. Full production retention integration, event/
   weather partitions and the full-month benchmark remain subsequent steps.
   Local checks passed November 23: four partitions/12 sample dates/84 maps;
   all dates reused on a second build. The real pruning adapter removed seven
   obsolete current maps while preserving the completed-year files/catalog.
   Browser checks passed month/year selection, boundary-grid selection,
   temperature views, date-link reload and Latest navigation. User review is
   next; no staging or production integration has occurred for this pilot.
3. **Representative-month benchmark.** Proposed first month: July 2025, with
   June input support. Measure missing downloads, raw/processed cache sizes,
   map/geometry payload sizes, build/render/upload time, browser loading and
   memory. This tests a monsoon-season window without assuming specific event
   counts. Also check selected winter, quiet and water-year-boundary dates
   before approving a bulk run.
   The [full July benchmark](daily-explorer-july-2025-pilot.md) passed local
   validation, reported November 24: 31 target dates, 60 supporting weather
   dates, 496 maps, 360 reports and 856 hazards. Recorded successful preparation
   batches totaled 437.286 s (1,560 requests; 126,359,015 transferred bytes);
   build batches totaled 1,155.080 s, with six event requests. Combined recorded
   work was 26m 32s, excluding user pauses and separate validation/preview.
   Seven PRISM sample dates were already reusable; this is not a fully cold
   rebuild timing. The final-call 133.987 s is not the full build duration,
   and its 9 built/84 reused counts describe the last weather batch.
   The viewer is about 191.6 MB; recorded storage categories sum to 610.5 MB,
   including duplicate work/render copies and selected shared weather inputs
   but excluding other raw event archives/metadata. Viewer bytes include
   all local files, not an initial browser page download. At July's rate,
   two complete years would be roughly 4.5 GB of viewer files, only an initial
   sizing guide before winter/source/payload comparisons. Next integrate the
   full July content with archive navigation, measure browser payload/loading
   and verify cross-month windows/retention before staging or bulk expansion.
   The [integrated local archive](daily-explorer-archive-integration.md) now
   routes July to its complete bundle and other sample months to PRISM-only
   viewers. It reuses verified assets without downloads/rendering, isolates
   month-specific controllers and retains supported shared selections/date
   links. Source bundles remain unchanged. Local validation/browser review
   precede staging; no new archive years are enabled in production.
   November 24 integrated checks passed for four months/36 dates. Browser
   review verified July's complete suite and June-supported thirty-day mean,
   saved date/settings restoration, clean switching to PRISM-only samples,
   year rollover and explicit unavailable handling for unbuilt dates. User
   local review is next; no downloads, new maps, cleanup or publication were
   performed by this integration build.
   The [staging trial](daily-explorer-archive-staging.md) passed November 24.
   The full staging daily run exited 0 in 2,781 seconds (46m 21s), ending
   12:02:37 America/Phoenix. Its archive digest was unchanged; all referenced
   source/rendered files passed, including July's 31 dates/496 maps/360 reports/
   856 hazards and the four-route/36-date integrated catalog. This is the
   whole daily-run time, not measured archive overhead. Production/permanent
   settings were unchanged. Next: seasonal checks before full-year expansion;
   keep the accepted staging bundle for those comparisons and later retention
   checks. No bulk backfill or cleanup is authorized by this acceptance alone.
   The [local seasonal checks](daily-explorer-seasonal-pilots.md) now target
   February 1–7 and June 24–30, 2025, with complete trailing weather support,
   reports, hazards and separate diagnostic releases (112 maps per window).
   June reuses 29 verified supporting dates from July; winter needs 36 dates.
   The user accepted both local seasonal windows. Their reusable caches remain
   available for the next increment; late June is a seasonal comparison, not
   a claim that every hazard type is absent.
4. **Resumable month batches.** After reviewing the measured plan, build one
   water year at a time, with per-source request/byte/time caps, checkpoints,
   retries, digests and a dry-run plan. Reuse verified artifacts; keep failed
   windows explicit. Publish nothing until a release bundle passes checks.
   The [WY2025 local runner](daily-explorer-wy2025.md) now scopes all twelve
   months/365 dates/5,840 maps, with capped resumable batches, pilot-cache reuse,
   30-day event lookback, adjacent-month metadata and a month-isolated preview.
   The user accepted the complete local year November 24. A manifest-only
   [staging transfer/publication trial](daily-explorer-wy2025-staging.md) is
   prepared with explicit staging guards and full daily-run retention checks.
   The user accepted the separate staging archive visually November 25;
   full daily-run retention, production promotion and cleanup remain separate
   steps. The [connected navigation pilot](daily-explorer-connected.md) now
   joins cached current dates and WY2025 under one year/month/date selector,
   with a current-return control, preserved compatible selections and settled
   frame sizing. Local acceptance includes the month-cycling fix, one-pass
   restoration and viewport-only thumbnail loading. The
   [static connected staging trial](daily-explorer-connected-staging.md) is
   prepared and reuses the accepted WY2025 release without map duplication.
   Staging acceptance, standard site-entry integration and daily-run retention
   remain pending. No maps or source bundles are rebuilt.
   A separate [WY2026 local runner](daily-explorer-wy2026.md) is prepared for
   October 2025–September 2026 with resumable monthly checkpoints and cached
   input reuse. November 25 inventory found all daily PRISM headers but only
   54/394 complete core-weather dates, so missing CORe/event downloads remain
   opt-in. The complete local WY2026 release now passes 12-month/365-date/
   5,840-map validation. Its standalone preview catalog and resize fixes are
   locally verified. Connected navigation now supports both accepted local
   archive years, read-only per-year mounts and archive ownership of overlapping
   retained dates; two-year local review and staging acceptance remain pending.
   The WY2025 staging trial continues independently.
   November 26: local combined navigation was accepted. WY2026 manifest-only
   export, checksum-verified staging import and combined static staging scripts
   are prepared, including a temporary-config full daily retention trial for
   both years. Transfer, VM acceptance and production promotion are pending;
   no archive map rebuild or raw-cache transfer is required. See the
   [combined staging guide](daily-explorer-two-year-staging.md).
   The user subsequently accepted the combined staging viewer and full daily
   retention of both years. A [production adapter and promotion guide](daily-explorer-connected-production.md)
   now prepare the standard entry point and persistent daily cron integration.
   Its final site-only staging check and production promotion remain pending.
   November 27 status supersedes those pending statements: combined staging
   review and full daily-run retention passed, followed by successful production
   publication (21m 55s) with both archive seals validated. Full-screen routing
   is applied to the final hazard HTML before cache versioning/sealing. The
   next scheduled production daily-run retention check remains outstanding.
5. **Staging, then production.** Validate every dated asset reference, report
   and unique-event counts, noon/UTC alignment, means/overlay coverage, year
   transitions, direct links and subsequent daily-run retention. Review actual
   storage/browser costs before approving WY2025/WY2026 expansion/promotion.

Two complete non-leap water years contain 730 dates: seven PRISM maps, three
daily weather maps and six weather-mean maps per fully supported date would
produce up to 11,680 PNGs, before current-year/buffer content. This is an image
count, not a storage estimate. Measure pilot bytes separately for published
maps/JSON/geometry, raw caches and processed caches; scale those observed
figures to produce a reviewable budget. Broad performance optimization remains
deferred, but this workload assessment is required to scope the backfill.

Daily cron should extend and revise recent data only, with bounded retries.
It must not rescan/rebuild all completed years. Revisions outside the normal
refresh window require an explicit targeted rebuild. Completed years remain
available across water-year rollover without silently dropping earlier dates.

### Cleanup after archive acceptance

**November 27 checkpoint: pause map cleanup here.** Dry-run audits and verified
recovery bundles are prepared; no audited original maps have been deleted.

| Environment | Reviewed candidates | Original bytes (GiB) | Recovery verification |
| --- | ---: | ---: | --- |
| Laptop | 445 | 0.367 | PASS; originals rechecked |
| VM staging | 1,248 | 1.030 | PASS; originals rechecked |
| VM production | 1,395 | 1.152 | PASS; originals rechecked |

All three audits reported zero scan issues. These are review candidates, not
proof of no external consumers. Source maps account for the proposals; rendered
maps were retained. Recovery storage on the same disk offsets the potential
savings until those bundles are moved or deliberately retired.

Verified VM recovery locations (relative to each respective project):

- Staging: `data/diagnostics/map-cleanup-recovery/20261127T020236-10d3c640e85754/`.
- Production: `data/diagnostics/map-cleanup-recovery/20261127T020537-10d4917b27f505/`.
- Laptop: `data/diagnostics/map-cleanup-recovery/20261127T004322-3804194b4f70/`.

The [audit](map-cleanup-audit.md) and [recovery tool](map-cleanup-recovery.md)
passed laptop tests and were committed/exported for VM execution without
changing the deployed checkouts. Recovery tests passed 21 assertions on the VM.
The [fresh cleanup preflight](map-cleanup-preflight.md) is implemented and tested
locally; the user's full laptop invocation was reported, but its final summary
has not been supplied. No preflight promotion or deletion implementation is
selected. It always reports deletion disabled and the production gate pending.

**Transfer packages are a separate, simpler cleanup.** Completed historic
monthly, station-history, regional-climate, interactive-monthly and original
archive-pilot transfer packages on the laptop total about 2.03 GiB and can be
retired after their already verified imports. Actual removal is not confirmed.
The two `swc-daily-explorer-wy2025.tar.gz` / `swc-daily-explorer-wy2026.tar.gz`
packages total another 4.22 GiB on the laptop, with matching copies previously
listed in VM `/home/crimmins/incoming/`. A one-time noon Arizona-time reminder
was scheduled November 27 to check today's production run before removing those
two packages and their matching `.sha256` files. The reminder does not delete
anything or certify run success. Keep them if either archive is not retained.

Do not remove imported `daily-explorer-wy2025-release` / `wy2026-release`
directories, published archives, raw/processed PRISM caches, viewer `.bin.gz`
payloads or any cleanup `recovery.tar.gz`. For map removal, a future separately
approved step must verify the production daily result, refresh references and
checksums while holding the relevant lock, preserve recovery, and validate the
result. Broad performance/storage redesign remains deferred.

Agreed November 24: after the archive is validated in production, inventory
unused files on the laptop and both VM checkouts, with a concrete keep/remove
list and estimated savings. Candidates include superseded pilots/previews,
duplicate temporary map renders, reproducible decoded/intermediate weather
files, obsolete diagnostics and completed transfer bundles. Keep source grids,
reference data, verified published releases, useful daily caches and a recent
production rollback set. Validate cleanup on the laptop and staging before
production; hold the relevant daily lock, verify resolved targets and rerun
publication checks. No cleanup/deletion is part of the current development
work. Consider sharing immutable completed-year assets between checkouts only
as a separately reviewed storage improvement.

## Suggested sequence

Follow the [priority order above](#priority-order-and-working-sequence).
Interactive Maps and automatic refresh are confirmed live November 17; no
promotion remains. The raster plotting fixes are also confirmed live November 17; no promotion
remains. Interactive Snow and automatic refresh are also confirmed complete;
PR #1 merged November 18 and both VM readiness checks passed at the main baseline.
The historical station viewer and automatic updates are confirmed complete in
production November 22; no promotion remains. Initial Daily Explorer backfill,
connected navigation and both archive-year production publication are now
complete; the next scheduled production retention check remains outstanding.
Pause map cleanup and broader performance work while selecting a new feature.
November 29 update: Streamflow, flood context, Explorer jump navigation and
automatic daily updates are confirmed complete on production. The previous
recommendation to begin a Streamflow pilot is superseded.
Recommended next development discussion (not yet selected): assess AZ/NM
wildfire incident and perimeter data as the next complementary impact layer.
Begin with source coverage, historical availability, timestamps, reuse terms,
payload size and incremental-update workload before choosing an implementation.
Do not portray a current perimeter as the perimeter on an earlier selected
date. Air quality and smoke remain separate follow-ups. Alternatives are a
bounded smaller-watershed gauge assessment or Historic Years links into the
existing connected Explorer, which would reuse already-published archives.
No new daily dependency or network expansion is authorized by this roadmap
update. NWS hazard development,
staging acceptance and November 23 production publication/checks are complete.
The next scheduled cron run remains a monitoring check. Performance improvements
were deferred November 22 until after more development. Keep the eventual
initial-release versus steady-daily comparison separate. Reconcile older
Historic Years release-status wording against actual VM bundles and published
coverage rather than treating old pilot/staging instructions as a fresh task.
Station seasonal histories, daily chart/CSV/layout enhancements, monthly
climatology and 7-/30-day weather means/retries are confirmed in production.
The November 13 full run closes the station/monthly/cache repair checks.
The November 14 production report closes historical seasonal snow anomalies.
Climate of the Region and all 39 maps were confirmed in production November 15,
including cached publication checks, catalog registration and stable links.
The PRISM comparison fixes are also confirmed complete in production November
15, including the cache rebuild steps; see [assessment and migration notes](prism-code-review-fixes.md). No promotion remains for either increment. Remaining
station extensions follow separately. External dashboard embedding/Arizona-only
exports remain separate. Heat metrics stay deferred until spring 2027; AI
synthesis remains deferred. Move one bounded increment through local review,
staging and explicit promotion before adding another daily dependency.

Keep the operational daily publisher stable while experiments run locally.
Retain the VM staging cache for development. The earlier report of 192 GB free
on /home is historical; check current usage before making cleanup decisions.
