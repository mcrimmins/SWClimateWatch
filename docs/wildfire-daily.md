# Wildfire daily integration — production verified

December 7, 2026 final acceptance: the next scheduled production run
`20261207T150002Z-2223656` published successfully in 57m 25s. Wildfire completed
the full next-day refresh through December 6 with 13 requests, zero pending
retries and 44.67 seconds elapsed. The success marker advanced; accepted commit
and production configuration were unchanged. All source/rendered Wildfire,
42-gauge/flood/timeline, hazards/reports, station-history, frame-sizing and both
archive-year checks passed. All four archive markers remained unchanged.
Maintenance acceptance is complete; no special follow-up run remains required.

December 6, 2026 correctness follow-up (staging, production promotion and the
subsequent December 7 scheduled verification are accepted): the active WY2027
window needs 13 source queries, while the
old 12-attempt ceiling repeatedly deferred the final daily-perimeter query. Its
cached response was valid but a day old; the scheduled run correctly reported
PARTIAL. The daily ceiling and post-run checker now share a 16-request limit.
Retry mode reserves room for queued requests while also refreshing other stale
inputs when capacity is available, preventing alternating daily retry queues.
The 12-hour freshness rule, 20-second per-request timeout, immutable historical
reuse, integrity checks and strict READY/zero-pending acceptance remain in place.
This is a correctness repair, not a new performance project. Earlier rollout
instructions below are historical; use the accepted current production settings.

Full staging acceptance at `8669501` on December 6: normal daily publication
exited 0; Wildfire READY through December 5 with 13 requests, zero pending retries
and 41.83 seconds elapsed. Source/rendered wildfire and connected releases,
expanded42/flood context, hazards/reports, station history, frame sizing and all
four source/rendered WY2025/WY2026 markers passed. Production HEAD/configuration
and permanent staging configuration were unchanged. Trial reports:
`/home/crimmins/.local/state/swclimatewatch-staging/wildfire-budget-test-20261206T100323-2125020`.
The optional weather warning is one missing CORe date queued for retry; it is
separate from the accepted Wildfire repair.

Production promotion at `2e684fd` passed December 6: the Wildfire-only refresh
fetched the one deferred query and completed READY through December 5 with zero
retries pending in 40.61 seconds. Cached site publication took 22m 05s. All
source/rendered event/Streamflow/flood/history/sizing checks, 54 current and 352
historic map checks, all four archive markers and production configuration hash
passed; the schedule was unchanged. Checkpoint:
`/home/crimmins/.local/state/swclimatewatch/wildfire-budget-production-20261206T132117-2125020`.
The same-day retry demonstrated recovery. The required new scheduled production
daily run under the 16-request allowance passed December 7 as recorded above.

November 30, 2026. The user accepted the isolated staging wildfire trial. This
increment adds wildfire to the standard connected Explorer and the normal daily
workflow. Production promotion is not part of this test.

## Behavior and limits

- Explicit opt-in: `SWC_WILDFIRE=true`; requires connected Explorer, Streamflow,
  storm reports and NWS hazards. Disabled deployments retain their existing behavior.
- Update runs after the Explorer/event/Streamflow updates, before publication.
- Historical source caches are reused. Current-water-year inputs refresh when
  at least 12 hours old; required missing inputs download even during retry mode.
- At most 16 HTTP attempts per run, with a 20-second request timeout. Successful
  raw pages survive errors. Pending inputs take priority on subsequent runs;
  obsolete date-specific request keys are dropped from the queue.
  Spare retry capacity also refreshes other stale active-window inputs; queued
  queries later in the traversal retain reserved capacity.
- Candidates must pass the source validator and match requested year/date windows
  before promotion. An incomplete refresh keeps the verified snapshot with its
  cutoff and an explicit notice. Missing timeline coverage stays unavailable.
  With no verified snapshot, publication stops instead of creating empty data.
- Operational cache keeps the current and previous snapshots. The daily builder
  removes its checked temporary work directory after validating the candidate;
  this does not remove raw inputs, imported releases or recovery bundles.
- Standard connected pages explicitly include the reviewed report/hazard assets,
  labels, compact hover details, wildfire rows, centered display grids, shared
  controls and consistent product headings. They are included in the owning
  connected publication seal before render/upload. Data refresh and cache-only
  publication are separate; publication does not make wildfire API requests.

Reports: `data/processed/wildfire-daily/workflow-status.csv` and
`data/processed/wildfire-daily/retry-pending.rds`. Daily log includes the cutoff,
HTTP attempts, pending retries and measured elapsed time. The initial review
runtime target is 180 seconds; the post-run check reports any overrun. Actual VM
full-run timing is still to be measured. The earlier isolated preparation used
six new requests, 85 KB and 41 seconds; that is not a daily live benchmark.

## Laptop: tests

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/test-wildfire-daily.R")
source("scripts/test-wildfire-staging.R")
```

Local checks cover historical reuse, freshness, retry priority, budget exhaustion,
valid zero counts, missing data, disabled/misconfigured runs, verified fallback,
first-run failure, atomic promotion and standard-page assembly. Existing daily
publish, connected publication and source-pilot regression suites also passed.

## Laptop: commit and push

Run each line separately in the terminal. Only this increment is staged.

```text
cd C:\Users\Crimmins\RProjects\SWClimateWatch
git add .gitattributes R/wildfire-daily.R R/wildfire-pilot.R R/wildfire-staging.R R/daily-publish.R R/daily-explorer-connected-staging.R scripts/check-wildfire-daily.R scripts/test-wildfire-daily.R scripts/test-wildfire-daily-staging.sh scripts/production.env.example tests/testthat/test-wildfire-daily.R docs/wildfire-daily.md
git diff --cached --stat
git diff --cached --check
git commit -m "Integrate wildfire events into standard Explorer and daily updates"
git push origin codex/historic-monthly-pilot
git rev-parse HEAD
```

No additional cache transfer is needed: the VM already has the verified public
wildfire seed and the accepted trial's newer raw caches. Keep those caches.

## VM: check out staging source

Use the new laptop hash, not the previous staging-trial hash. This block holds
only the staging lock and preserves tracked local edits in a stash. It does
not touch production or apply old generated-page stashes to the new code.

```bash
cd /home/crimmins/RProjects/SWClimateWatch-staging
(
  set -euo pipefail
  expected_commit=PASTE_NEW_LAPTOP_COMMIT_HASH_HERE
  [[ "$expected_commit" =~ ^[0-9a-f]{40}$ ]] || { echo 'STOP: replace expected_commit with the new laptop hash.'; exit 1; }
  exec 9>/home/crimmins/.local/state/swclimatewatch-staging/daily.lock
  flock -n 9 || { echo 'STOP: another staging job is running.'; exit 1; }
  git fetch origin codex/historic-monthly-pilot
  test "$(git rev-parse FETCH_HEAD)" = "$expected_commit"
  git stash push -m "Preserve staging tracked changes before daily wildfire integration"
  test -z "$(git status --porcelain --untracked-files=no)"
  git switch --detach "$expected_commit"
  test "$(git rev-parse HEAD)" = "$expected_commit"
  git log -1 --oneline
  test -f scripts/test-wildfire-daily-staging.sh
  echo 'PASS: staging daily wildfire checkout ready.'
)
```

After that succeeds:

```bash
cd /home/crimmins/RProjects/SWClimateWatch-staging
bash -n scripts/test-wildfire-daily-staging.sh && bash scripts/test-wildfire-daily-staging.sh
```

This runs tests, creates a temporary configuration enabling wildfire for this
process, invokes the normal readiness check and **full daily runner**, then
checks the new workflow report, standard source/rendered pages, shared layout,
seals and both imported archive markers. The runner owns the staging daily lock;
no nested lock is held over it. Another staging job causes a stop, not concurrent
publication. The wrapper verifies that a new report was actually written.
Production and permanent environment files are unchanged.

## Review and required evidence

Review the normal page, not the isolated trial:
<https://cales.arizona.edu/climate/watch-staging/pages/daily-explorer.html>
and the full-screen entry:
<https://cales.arizona.edu/climate/watch-staging/daily-explorer/connected/index.html>.

Check current dates, both archive years, Reports/Hazards/Fires/High flow rows,
formatted hover details, short-window alignment, 7/30-day display grids,
product headings, jump links and wildfire activity/type/size filters. Summary
windows still end on the selected date; display grids center on it.

Acceptance requires a completed `READY`, `mode=live` refresh within the
16-request budget, zero pending retries, source/rendered validation and visual
approval. A `PARTIAL` run is safe to inspect but needs investigation/retry
before promotion. To verify a completed run after midnight, supply its explicit
Phoenix run date; doing so does not fetch data or claim a new refresh:

```bash
cd /home/crimmins/RProjects/SWClimateWatch-staging
set -a
source /home/crimmins/.config/swclimatewatch/staging.env
set +a
export SWC_WILDFIRE=true SWC_DAILY_CONNECTED=true SWC_STREAMFLOW=true SWC_NWS_HAZARDS=true SWC_STORM_REPORTS=true
Rscript scripts/check-wildfire-daily.R 2026-11-30
cat data/processed/wildfire-daily/workflow-status.csv
```

Use the actual completed run date if different. Production promotion and
permanent scheduled opt-in remain separate, pending this acceptance.
