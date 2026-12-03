# Local workflow timing instrumentation

December 3: implemented locally, with offline tests. No VM code, environment,
schedule, data, running job or published site has been changed. This increment
adds measurements; it does not optimize calculations, change cache decisions,
reduce validation or extend the 14-day storm-report refresh.

## Local checks in RStudio

Run from the project root:

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/test-update-cycle-timing.R")
source("scripts/demo-update-cycle-timing.R")
options(swc.timing.review.path = swc_timing_demo_path)
source("scripts/review-update-cycle-timing.R")
View(swc_timing_review$stages)
View(swc_timing_review$totals)
```

The test runner exercises the real map dispatcher, daily orchestration and
publication sequencing with synthetic fixtures and mocked builders/external
commands. It checks unchanged return values, single execution, failure
propagation, restored context, parent/child links, preserved map-family failure
evidence, and validators stopping uploads. Existing map-plan, daily-update,
daily-publish, deployment and 42-gauge production checks are included.

The demonstration uses two fake map families and four fake stage commands.
No source downloads, real map builds, site rendering, notifications or S3
commands run. Its measured durations are only a report-format demonstration,
not a performance benchmark. Reports live under
`data/diagnostics/update-cycle-timing/local-demo/`; test timing observations
under `local-tests/` are synthetic too.

## What a later accepted daily/staging run will measure

- Each enabled PRISM map family, including retained-freeze layout refresh.
  Existing `map-update-timings.csv` remains available and is now saved on normal
  R error exits as well as success. Disabled families retain their legacy
  SKIPPED rows and do not execute a builder.
- Daily component boundaries: PRISM, Explorer, weather, storm reports, hazards,
  Streamflow/flood context, Wildfire, snow, stations, Monthly Climate,
  Interactive Maps and source fingerprints.
- Every cached-source staging command, browser-asset versioning and connected
  publication staging.
- Quarto rendering, command-based rendered checks, in-process Explorer,
  synopsis, callback and connected-publication validations.
- Stable-link staging/validation, remote cache-policy lookup, each separate S3
  upload or preview pass, optional cache-header migration and publication
  metadata commit.

The shared event CSV defaults to
`data/diagnostics/update-cycle-timing/events.csv`. Rows include run/span/parent
IDs, process ID, stage/category, START/END, status, UTC timestamps and elapsed
wall seconds. START rows preserve evidence if a process is killed before an END
can be written. In-process errors record FAILED and retain the original error;
the timer does not turn a failed validator into success. A failed timing-file
write emits a message and leaves the underlying workflow result unchanged.
Arguments, credentials, data payloads and error text are not serialized.

The root run ID and parent span are inherited by synchronous Rscript children,
so child map-family timings can be related to their staging/daily parent.
Use one report per checkout under the existing daily lock; this is not a
concurrent multi-writer profiling service. Timing adds small file/log overhead
and is intended first for bounded staging measurements.

To inspect real measurements later:

```r
options(swc.timing.review.path =
  "data/diagnostics/update-cycle-timing/events.csv")
source("scripts/review-update-cycle-timing.R")
View(swc_timing_review$stages)
```

The reader selects the most recently recorded run unless
`options(swc.timing.review.run = "exact-run-id")` is set. Parent totals appear
separately and unfinished spans are reported. Nested component and child-stage
durations overlap: do not sum all rows. A COMPLETE timed function may return a
domain status such as PARTIAL; timing status describes function execution,
while the existing workflow reports remain authoritative for data quality.

`SWC_TIMING_PATH` can select an absolute CSV path outside published assets;
`SWC_TIMING_ENABLED=false` disables event logging. The normal startup commands
need no new flags after this code is accepted. The read-only VM collector also
recognizes the new timing messages and existing map-group messages.

No need to commit, copy files to the VM, update its checkout or run either
publication entry point while the current production job is running. After
local review, stage this instrumentation in a separate controlled release and
collect representative new-date and cached-run timings before optimizing.

## Full staging measurement run

Staging preflight correction: the first attempt at `ea83565` stopped during
offline tests before the measured daily update. The inherited connected/42-gauge
feature flags caused fixture tests (whose working directory is tests/testthat)
to enter operational guards and attempt relative module loads. The offline
runner now temporarily disables operational feature flags, uses the regional32
fixture default, and removes destination/state, notification and API-key values
within that R process. All prior values are restored on exit, including errors;
the shell and actual staging daily settings remain intact. The regression
command below enables staging-like flags before running the full offline suite
and verifies restoration afterward, without live source or publication calls:

```r
source("scripts/test-update-cycle-timing-staging-env.R")
```

Local tests and demonstration passed; the next authorized step is a full
staging daily cycle with real measurements. Commit the explicit paths in
`scripts/update-cycle-timing-files.txt` and push the existing development branch.
This list includes the read-only collector, its tests and assessment notes; it
does not include unrelated work or the accumulated roadmap edits.

On the VM, preserve staging tracked changes under its daily lock, fetch and
detach staging at the exact laptop commit, and then release that setup lock.
Do not change production's checkout. Run:

```bash
bash -n scripts/profile-update-cycle-staging.sh
bash tests/test-update-cycle-staging-guards.sh
bash scripts/profile-update-cycle-staging.sh
```

The safety tests use fixture locks only. The runner requires the exact staging
checkout/destination/state paths and momentarily probes the existing production
lock through a read-only descriptor. If production is active, it stops and asks
you to retry after that job finishes. It does not keep a production lock that
could block cron. Another production job could start later; this is not a
cross-project scheduler. Choose a period clear of the next production start.

The runner loads existing staging settings and the private VM USGS key, then
uses a temporary staging configuration with the accepted expanded42/event flags,
the existing frame-sizing checks and an absolute, unique timing CSV path.
Permanent staging and production environment files are hashed before/after and
are not edited. Production's code commit is also compared before/after. Only
staging code is checked out and only the staging S3 destination is used.

Before measuring, offline checks and cached Monthly Climate page reconciliation
run under the staging lock. The normal readiness check and full daily runner
then manage their own staging locks. The complete cycle may catch up several
dates if staging is behind; no map rebuild is forced to obtain a measurement.
The wrapper rejects a skipped daily run without new status reports and checks
the 42-gauge source/rendered roster and timeline, dated NOAA context, six sizing
assets and both unchanged archive release markers after completion.

Reports are retained outside the checkout under:

```text
/home/crimmins/.local/state/swclimatewatch-staging/update-cycle-timing/staging-TIMESTAMP-PID/
```

Share `timing-reports.tar.gz` from the printed directory. It contains
`events.csv`, `stages.csv`, `totals.csv`, `measurement-summary.csv` and
`review.txt`. Keep the complete `measurement.log` for failures or detailed
workflow/freshness review; do not treat fixture-test timings in that log as real
measurements. A successful measured publication includes separate completed
staging, rendering, validation and upload spans. If maps were legitimately
skipped, the measurement check says so; use a future normal new-date run to
collect map-family costs. No full archive/map/cache bundle needs transferring.

Expected final message:

```text
PASS: full staging daily timing run published and verified; production code and configuration unchanged.
```

Failure leaves timing evidence in the printed directory and removes only the
temporary configuration file. No production promotion is part of this step.
