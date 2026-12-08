# Read-only update-cycle assessment

**Closed:** the user ended further efficiency optimization December 4. The
resulting daily-run maintenance fixes completed staging/production rollout and
final scheduled production verification December 7, 2026. No further performance
implementation or special acceptance run is pending. The collection procedures
and dated investigation below are retained for reference, not an active task.

Start with existing evidence while the current VM job continues. Do not switch
branches, pull code, run a second updater, render, hash/scan the archive tree or
acquire the daily lock for this assessment. The collector never invokes those
actions and writes only a newly created directory outside both live checkouts
and scheduler state directories. Process names and counters are collected,
without process arguments, environment variables or configuration contents.

From the laptop terminal:

```bat
cd C:\Users\Crimmins\RProjects\SWClimateWatch
scp scripts/assess-update-cycle.py crimmins@10.222.142.128:/home/crimmins/incoming/assess-update-cycle.py
```

From a second VM terminal (Python 3.8+; no packages to install):

```bash
command -v python3
assessment_dir="/home/crimmins/update-cycle-assessments/$(date +%Y%m%dT%H%M%S)-$$"
nice -n 10 python3 /home/crimmins/incoming/assess-update-cycle.py --output "$assessment_dir" --max-logs 12 --sample-seconds 20
cat "$assessment_dir/README.txt"
cat "$assessment_dir/runs.csv"
cat "$assessment_dir/resources.txt"
```

The default assessment reads up to 12 native runner logs per production/staging
state directory, at most 8 MiB plus the first 64 KiB of each large log. Enclosing
promotion logs are excluded to avoid duplicate wall times. Missing log paths or
optional resource commands are reported, with no install attempted. Existing
report directories are never overwritten. The short resource sample has small,
nonzero overhead; it does not run a stress test or a benchmark.

Outputs:

- `runs.csv`: code/destination, start/end, runner and workflow elapsed seconds,
  publication result, finish status and last recognized stage.
- `timing-evidence.csv`: recognized stage markers and component summaries.
  These may repeat or overlap; they are not additive measurements.
- `resources.txt`: uptime/load, free memory, filesystem space, process names and
  lifetime CPU/RSS counters, visible scheduler lock holders, and a roughly
  20-second `vmstat` sample. The first vmstat data row is since-boot averages;
  use subsequent rows for the sample. Lock ownership is observed, never changed.
- `README.txt`: collection limitations and missing-path notes.

Repeat the same invocation with a new output directory after the run completes;
use `--sample-seconds 0` if only final log results are needed. The first report's
in-progress run is not a failure or final runtime sample. If desired, include
more history with `--max-logs 30` (up to 50 per environment).

Review daily runs separately from readiness checks and failed attempts. Compare
similar cache/source-change workloads and code versions, including any overlap
of staging/production process activity. CPU pressure, I/O wait, swapping and
concurrent jobs are leads, not proof from one short sample. Existing logs do not
provide reliable separate wall times for every copy, hash, validation, render
and S3 step. Do not assign missing time to any one of them by subtraction. Add
bounded stage timing locally and validate on staging in a later increment only
after this initial evidence identifies the missing measurements.

Keep publication/source integrity checks, automatic retries, the 14-day storm
report refresh and both archive years intact. No runtime reduction is claimed
by adding this assessment tool. The December 1 accepted run took 39m 31s; the
earlier user-reported 1h 8m run is a separate observation.

## December 3 initial VM evidence

Collected at approximately 08:33 Arizona time while the December 3 production
run continued. The R process had about 93% lifetime CPU usage (one core), and
the subsequent short vmstat intervals showed roughly 74–75% aggregate CPU idle,
zero I/O wait and no swap activity. About 11.6 GiB RAM and 145 GB filesystem
space were available. This sample supports investigating CPU work within R;
it does not establish hardware pressure or identify a specific active function.
Only one daily-run R process appeared among the displayed high-CPU processes;
that is not a complete historical concurrency assessment.

The December 1 promotion rerun and December 2 scheduled run used commit
`ccb5034ec94b0ec3e140c5d147e2589178d9e8c0`, but had different workloads:

| Recorded component | December 1 rerun | December 2 scheduled | December 3 partial capture |
| --- | --- | --- | --- |
| Full workflow | 39m 31s | 58m 58s | Not finished in this capture |
| PRISM map products | Skipped | 10m 43s | 10m 25s |
| Daily Explorer initial build | 0 rebuilt; 4.8 s | 4 rebuilt; 64.4 s | 4 rebuilt; 63.4 s |
| Station history | 0 rebuilt; 0.81 s | 62 annual chunks rebuilt; 93.791 s | 62 rebuilt; 96.106 s |
| Interactive Maps first preparation | 91.11 s | 94.971 s | Not yet captured |
| Streamflow | 10.1 s | 12.9 s | 11.7 s |
| Flood context | 6.4 s | 5.0 s | 5.2 s |

December 2 processed 24 PRISM fields and rebuilt maps; December 1 processed none
and skipped maps. The map-products stage alone represents about 55% of the
19m 27s difference between workflow totals. This is measured workload cost, not
proof that the rebuild was unnecessary or that all of that cost can be removed.
New dates and revisions must still update dependent products. Review per-family
map timings and dependency/cache reuse before selecting an optimization.

Both completed runs rendered a 213-page site and performed cached staging,
source/rendered validations and several S3 upload passes. Those stage boundaries
currently lack reliable individual wall times. Instrument them for a later
staging trial rather than assigning the remaining elapsed time by inference.
Interactive Maps' roughly 90-second first preparation even on the rerun is
another bounded investigation target, distinct from its later 2-second reuse.
Do not sum repeated summaries or nested component measurements.

The captures also show Wildfire PARTIAL with queued retries on December 2/3,
November monthly downloads pending on December 2, and one weather date awaiting
retry. Keep these freshness issues separate from performance conclusions and
check the completed December 3 result. Nothing was changed on the VM by this
local review; no optimization or saving has been demonstrated yet.

## December 3 completed staging measurement

Run `staging-20261203T123458-1830947` completed the full staging daily workflow
in **1h 38m 45s** (runner 5,926 s, exit 0). Measurement validation passed:
**78 completed spans, 26 map families, zero failed spans**. Source/rendered
42-gauge/flood/timeline checks, six sizing assets and both 730-date archive
release markers passed. Permanent staging/production environment checksums
matched, and the wrapper confirmed production code was unchanged.

This is a catch-up plus monthly-rollover workload, not a directly comparable
steady daily run: 30 PRISM fields changed/processed, six Explorer dates rebuilt,
three SNODAS grids processed, and November Monthly Climate completed with 21
changed inputs and 24 products built in about 5m 55s. Existing queued weather
and Wildfire gaps remained explicit. The printed timing evidence gives:

- Site-publication parent span: **1,307.794 s** (about 21m 48s), containing
  cached staging, rendering, validation and uploads.
- Mutable pages/assets/data upload child span: **110.053 s** (about 1m 50s).
- Post-publication source fingerprint, outside the publication parent:
  **80.392 s** (about 1m 20s).

Do not add the upload child to its publication parent. The complete
`events.csv`, `stages.csv` and `totals.csv` have now been reviewed locally; the
ranked findings follow below. No optimization
or instrumentation-overhead conclusion follows from this heavier run alone.
Reports are on the VM under the staging state directory's
`update-cycle-timing/staging-20261203T123458-1830947/`, packaged as
`timing-reports.tar.gz`. The offline-test environment isolation fix was required
before this attempt; the first attempt stopped before the measured daily cycle.

## Detailed review of the copied staging report

Source: `data/diagnostics/update-cycle-timing/staging-20261203-timing-reports.tar.gz`.
All five archive members are regular report files. Calculations use END spans
and direct parent links. Root and sibling intervals had no overlap greater than
20 ms; root spans account for about 99.96% of the 5,925-second workflow. Parent
totals are not added to their children.

| Measured work | Elapsed | Interpretation |
| --- | --- | --- |
| PRISM update, including map families | 41m 11s | Largest top-level component |
| All 26 map families, within PRISM | 39m 57s | Nested inside PRISM, not an additional cost |
| Dry-spell family, within map total | 22m 42s | 57% of map-family time; 23% of full workflow |
| Complete station update | 18m 36s | History chunk refresh was only about 95 s of this total |
| Cached publication staging, including connected staging and stable links | 8m 37s | Parent/child double-counting excluded |
| Publication validations | 6m 30s | Connected-publication validation alone: 3m 25s |
| Monthly Climate | 5m 55s | November build/revision cycle; not an every-day cost |
| Quarto rendering | 3m 57s | Smaller than calculation/staging costs |
| Two source-site fingerprints | 2m 57s | 96.414 s before publication, 80.392 s afterward |
| Three publication upload passes | 2m 42s | Mutable-data pass: 1m 50s of this total |
| Interactive Maps preparation | 2m 00s | Later reuse/validation investigation target |

Dry-spell maps and station updating are independent and together consumed
41.8% of the workflow. Other costly map families were wet-day intensity
(2m 56s), very-wet contribution (2m 46s), temperature rolling percentiles
(2m 30s) and precipitation percentiles (1m 57s).

Recommended priorities, based on measurements and code review:

1. **Small first implementation: conditional pre-publication fingerprint.**
   The code hashes the source tree before checking flags that already require
   publication (READY Streamflow/Wildfire or explicit force). Make this scan
   conditional while preserving source/preflight checks and post-success marker
   semantics. The measured pre-scan is 96 s; this is an opportunity, not a
   demonstrated saving. Keep the final fingerprint until an equally safe
   replacement is tested.
2. **First substantial investigation: dry-spell cache behavior.** The existing
   code already reuses verified same-date caches and can increment from the
   previous calendar day. Missing/invalid previous-day parents, revised sources
   or non-advancing seasonal samples fall back to a historical raster
   calculation. A missing parent is plausible in this multi-day catch-up, but
   the report does not identify the actual branch. Confirm manifest/log
   provenance and compare ordinary next-day, gap, revision and leap-date cases.
   Preserve thresholds, missingness, censored-lookback guards and percentiles.
3. **Station internals, then reuse unaffected work.** Add substage timings for
   observation refresh, period/historical summaries, daily chart normals and
   records, monthly references, seasonal plots, audit and final staging. Some
   reference caches already exist; check their reuse/invalidation before adding
   new caches. The 95-second history timer does not explain the 18m 36s total;
   the remaining time is not yet attributable to any one station operation.
4. **Repeated immutable archive verification and copying decisions.** Connected
   staging used 3m 09s and connected validation 3m 25s; whole-site fingerprints
   also rescan source archives. Reuse verified evidence bound to exact release
   contents and validator policy while still checking changed source/rendered
   assets. Do not replace integrity checks with unchecked modification times or
   remove them wholesale.
5. **Other map families, then render/upload refinements.** Identify expensive
   subcalculations and cache paths before parallelizing. A broad incremental
   Quarto-render or upload-policy overhaul is not the first choice given these
   measured costs.

No total-runtime target or guaranteed saving is established from this single
catch-up/month-rollover sample. Streamflow/flood (~16 s), storm reports (~6 s)
and Wildfire (~43 s) are small relative to the leading costs; preserve their
coverage, retries and selected refresh policies. No operational code or VM
settings were changed during this report review.

## December 4 VM dry-spell provenance: revise optimization priority

The original staging build log identifies two complete historical-reference
passes for the December 2 target: 365-day lookback (8m 09s), then 730-day
lookback (13m 29s). Together those reported computations account for about 95%
of the 22m 42s dry-spell map-family span. Expansion was required by the existing
lookback-censoring guard, not an arbitrary display setting.

The subsequent manifest output explains the cache-path difference:

- Staging has November 29 (direct, built November 30) and December 2 (direct,
  built December 3 at 20:07:51 UTC). It has no recorded November 30 or December 1
  parents in this interval. The current implementation requires the immediately
  previous calendar day for incremental reuse, explaining the catch-up fallback.
- Production records incremental builds for November 28, 29, 30 and December 1,
  2 and 3. The December 3 cache was built December 4 at 15:07:56 UTC. Each
  recorded parent points to the previous day and each parent file exists.
- All shown records use cache version 3, the 1991–2020 reference, centered
  five-day samples (150 layers), a 730-day lookback and zero censored cells.

Production's ordinary next-day reference-cache path is therefore working. The
22-minute historical rebuild must not be treated as a routine production cost
or promised saving on every run. This does not measure the actual per-family
production duration; the production code has not yet received the timing change.

Revised order after the already tested conditional-fingerprint change:

1. Instrument station-update internals and measure ordinary new-date versus
   cached work; the catch-up station parent span was 18m 36s, but only about
   95 seconds was its historical-chunk refresh.
2. Investigate repeated connected-archive staging/validation and source hashing
   while preserving source/rendered integrity gates.
3. Keep a faster direct dry-spell rebuild as a bounded lower-priority resilience
   task for staging gaps, bootstrap, revisions and invalidated parents. A correct
   optimized direct computation is preferable to assuming stepped catch-up is
   faster: the synthetic stepped benchmark did not demonstrate a benefit.

No operational algorithm, cache, VM checkout or configuration was changed by
this provenance review. Do not copy production cache files into staging without
a separately verified transfer procedure or bypass revision/checksum guards.

## December 4 assessment closed: stability release closeout

User decision: stop additional runtime optimization and close this assessment.
The preliminary estimate of 5–10 minutes of possible savings did not justify
additional complexity. It was not a demonstrated performance gain. The priority
lists above document the investigation and are no longer an active implementation
plan. No new freeze/reference caches, historical-summary caches, archive-check
reuse or incremental rendering changes were implemented for these proposals.

The accepted scope is the already tested workflow/station timing instrumentation,
conditional pre-publication fingerprint and correctness fix for stale USGS series
metadata. Preserve the final fingerprint and successful-publication marker rules;
do not weaken roster, source/rendered, checksum or freshness gates.

### Staging evidence

- Tested commit: `ae08e27ba85ae34c6f8014eed7b797ff62b33a06`.
- Streamflow-only live run: all 42 gauges through December 3, 2026; 43 requests,
  including one series-metadata repair for Santa Cruz at Tucson; 11.81 seconds
  end-to-end; zero stale/failed gauges, zero bootstrap/statistics requests.
  Forty gauges supported historical categories and two were observations-only.
- Full measured run: `staging-20261204T145138-1945937`; 899 spans, zero failed
  spans, zero map families (generation correctly skipped by the cache policy).
  Publication completed in 1,212.696 seconds. This is a publication duration,
  not a measured total daily duration or an optimization saving.
- All 62 station UID measurements passed. Station update was 604.666 seconds;
  exclusive period summaries 167.277 seconds and freeze calculations 161.649
  seconds. These child costs are included in the station total.
- Other observed stages: Quarto 236.999 seconds, connected validation 215.921,
  connected staging 181.514, Interactive Maps preparation 129.707, main asset
  upload 111.130, final source fingerprint 81.964. Timers can overlap.
- The staging wrapper verified dated expanded42/flood/source-rendered releases,
  both archive markers, frame-sizing assets and complete publication timings
  before creating the nine-file report bundle. It checks staging/production
  configuration hashes and production HEAD remain unchanged.

The earlier failed timing run was correctly stopped before upload when Tucson
was absent from the 42-gauge candidate. Its cached metadata end date had aged
beyond the selector's seven-day tolerance. The repair refreshes metadata only
after failed cached selection, at most two HTTP requests per run within the
existing 60-request/time limits, and still rejects ambiguous/failing sources.
The first repair trial stopped in offline tests because they inherited live
expanded42 settings; the runner now isolates and restores its environment.
The inherited-settings regression and live repair subsequently passed.

### Release acceptance still required

Staging acceptance does not establish production deployment. Promote the tested
maintenance release through the normal locked production process, then verify a
successful scheduled production cycle, current source dates and retry notices,
all 42 gauges, dated flood context, both archive years and publication checks.
Production promotion and scheduled-run acceptance remain unconfirmed here.
The current production schedule/configuration must not be changed merely to
collect more performance measurements.

Existing CORe retries, month-rollover readiness/reconciliation and warning
attribution remain ordinary operational follow-ups. Keep the agreed 14-day
storm-report refresh; broader late-report polling stays low priority. These
follow-ups do not reopen the efficiency assessment or require new cache policy.

### December 6 production verification: Wildfire budget mismatch

The scheduled production run passed publication/success-marker and expanded42
Streamflow/flood/source-rendered checks through December 5. The strict Wildfire
check then stopped acceptance: 12 requests, one retry pending, no source error.
A read-only audit found exactly 13 active WY2027 queries. The final daily-fire
perimeter feature query retained its verified December 5 response while the other
twelve queries were refreshed December 6. Final closeout remains pending; checks
after the Wildfire validator in step 3 were not reached.

This is a correctness issue rather than an efficiency opportunity. A local repair
shares a bounded 16-request allowance between the updater and acceptance checker.
Retry mode reserves capacity for queued queries and uses spare capacity for
other stale inputs, so an old queue does not cause alternating stale subsets on
successive daily runs. The original 12-hour freshness rule and 20-second request
timeout remain. The hard cap, verified-cache fallback, missing-data distinction,
historical reuse and strict READY/date/zero-pending acceptance remain enforced.
Local mocked-source tests cover the 13-query workload over multiple days and the
old retry queue. Staging and production acceptance for this repair are pending.
No schedule or production setting was changed locally, and efficiency work stays
closed.

December 6 staging follow-up at `8669501`: full daily publication passed and
exited 0. Wildfire READY through December 5 with 13 requests, zero pending
retries, 41.83 seconds. Source/rendered checks, expanded42/flood context,
hazards/reports, station histories, frame sizing and both archives passed;
production HEAD/configuration and permanent staging settings stayed unchanged.
The 1h 25m 51s cycle processed 30 changed PRISM dates and rebuilt maps, so it is
not comparable to the earlier cached timing sample. One CORe weather date remains
queued for normal retry (29/30 recent; 95/96 Explorer dates). No performance
investigation is reopened. Production repair rollout and a successful subsequent
scheduled verification remain required for final closeout.

December 6 production promotion at `2e684fd` subsequently passed. A bounded
Wildfire-only refresh fetched the one deferred query (READY, zero retries pending,
40.61 seconds), followed by successful cached site publication in 22m 05s. All
post-publication checks passed: source/rendered Wildfire/Streamflow/flood/hazards/
reports/history/sizing, 54 current and 352 historic maps, both archives and
unchanged production configuration. The schedule stayed unchanged. These are
promotion/recovery results, not a new scheduled daily-run benchmark. Verify the
next scheduled production cycle before closing maintenance acceptance; the
efficiency assessment remains closed.

### December 7 final scheduled verification — maintenance complete

Run `20261207T150002Z-2223656`, dated December 7, completed PUBLISHED in
3,445.117 seconds (57m 25s), with `published=TRUE` and no workflow error.
The post-promotion success marker advanced; accepted commit and production
configuration were unchanged. Wildfire was READY through December 6 with 13
requests, zero pending retries and 44.67 seconds, confirming a complete fresh
next-day cycle rather than a same-day cache recovery.

All final validators passed: 42-gauge live refresh and timeline populations,
dated NOAA flood snapshots (35 matches/26 threshold/20 impact sites),
source/rendered Wildfire, hazards and storm reports, all 62 station histories,
frame sizing and all four source/rendered WY2025/WY2026 release markers (730
archive dates). Streamflow used 42 requests in 11.27 seconds; flood context used
seven requests/six reference refreshes in 4.58 seconds. Hazards had no stale,
deferred or pending windows; all 98 storm-report dates were available with no
stale/missing dates. The maintenance release and stability follow-up are closed.

This duration is an observation, not a measured optimization saving or a runtime
guarantee for different workloads. Ordinary source freshness/retry and monthly
monitoring continue. The earlier optional CORe retry is not assessed by this
verification output and is not a maintenance-closeout blocker. No new caching,
archive-validation shortcut or rendering optimization is selected.
