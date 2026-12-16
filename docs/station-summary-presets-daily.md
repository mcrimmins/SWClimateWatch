# Standard station monsoon/water-year summaries: daily staging test

December 15, 2026: isolated staging accepted; standard daily integration is
prepared for testing. Production promotion remains pending.

`SWC_STATION_SUMMARY_PRESETS=true` adds Monsoon (June 15–September 30,
season to date or latest completed season) and Water year (October 1 through
the verified snapshot) to the standard station build. The original five periods
keep their original calculation. All seven are screened by the publication
audit; chart dates and daily CSV exports use the selected interval, while
snapshot identity and freeze statistics remain separate. Seasonal, monthly
climatology and historical tools remain connected.

## Laptop checks and commit

In RStudio, from the project root:

```r
source("scripts/test-station-summary-presets-daily.R")
# Optional real-cache smoke build of all seven periods and the screened writer:
source("scripts/check-station-summary-presets-standard-cached.R")
```

The optional smoke build writes only
`data/diagnostics/station-summary-presets-daily/local-check/`. It reads existing
station observations/details and the current five-period preview; it neither
refreshes observations nor changes the standard local page or site output.
It may rebuild private references after code or historical observations change.

Commit only the explicit manifest, preserving unrelated files:

```bat
cd /d C:\Users\Crimmins\RProjects\SWClimateWatch
git add --pathspec-from-file=scripts/station-summary-presets-daily-files.txt
git diff --cached --stat
git commit --only --pathspec-from-file=scripts/station-summary-presets-daily-files.txt -m "Integrate cached station monsoon and water-year summaries into daily staging"
git push origin codex/synopsis-impacts-staging
git rev-parse HEAD
git status --short
```

No cache transfer is needed. The VM uses its own 62 station observation caches.
The persistent reference/summary cache is
`data/processed/acis-stations/station-summary-presets/` in that checkout. Code
or historical-input changes invalidate the corresponding cache keys. First
setup can rebuild references; measure subsequent new-day/replay work separately.
The accepted isolated VM measurements were 61.784 seconds initial setup,
16.550 seconds for a new day and 5.535 seconds for replay, with zero requests.
These measure the added engine, excluding normal refresh, existing station
summaries, chart generation, rendering, validation and upload.

## VM full staging cycle

Fetch and check out the exact laptop hash under the staging lock, preserving
tracked generated changes with a stash. Do not change the production checkout.
After releasing the setup lock, run:

```bash
bash -n scripts/test-station-summary-presets-daily-staging.sh &&
bash scripts/test-station-summary-presets-daily-staging.sh
```

The runner checks the dedicated staging destination/state, uses the existing
private USGS configuration, runs offline tests, then runs the standard locked
daily workflow with a temporary staging-only preset flag and all existing
accepted Explorer/Home/synopsis flags. It requires a fresh station workload and
successful publication record, checks standard rendered seven-period data and
CSV/browser behavior, compares the published S3 station CSV, validates existing
regional/Home/synopsis/42-gauge/flood/wildfire products and both archive seals,
and verifies production HEAD/configuration and the original staging settings
are unchanged. It backs up and appends the staging preset flag only after all
checks pass. A concurrent staging run causes a stop; retry after it finishes.
An upstream PARTIAL result remains a failure of full release acceptance; it is
not bypassed by the station feature check.

Before upload, matching source/rendered station rows, endpoints and assets are
required. The station success record is written only after uploads finish,
never in deployment dry runs. Failed validation retains the previous success
record. The read-only checker requires matching date, source/rendered hashes
and the successful record.

## Review after the run

Open [staging Station Conditions](https://cales.arizona.edu/climate/watch-staging/pages/station-conditions.html).
Review all seven choices, date/year labels, multiple stations and metrics,
selected charts, exported CSV intervals and the independent history tools.

```bash
Rscript -e 'print(read.csv("data/diagnostics/station-summary-presets-daily/workload.csv"),row.names=FALSE)'
```

For the read-only publication checker, first load staging.env with exported
variables, set `TZ=America/Phoenix`, then use:

```bash
Rscript scripts/check-station-summary-presets-daily.R "$(date +%F)"
```

Expect 62 configured stations, seven periods, 434 rows and zero additional
source requests. Reference hits/builds, both preset hit/build counters and added
engine seconds are reported. Historical revisions and calendar-year boundaries
can legitimately rebuild references. The full daily cycle's existing timing
report records `station.summary_presets` separately from the other station work.
