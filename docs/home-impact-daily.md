# Home 30-day impact summary: daily integration

The accepted static summary is opt-in in the standard Home Maps tab through
`SWC_HOME_IMPACTS=true`. Staging runs after the current Explorer and synopsis,
using the READY climate cutoff and a trailing 30-day noon-UTC interval.
The existing cache adapter accepts optional period/source selection; the
seven-day synopsis behavior stays the default. Home reads only reports and
wildfire, without source requests or importing historical pilot dates.

Report file dates/checksums, wildfire release seals/current refresh status and
cross-water-year coverage are verified. Revisions are deduplicated. Missing
coverage is labelled rather than described as zero activity. The accepted PNG,
plain-language labels, distinct water-related colors and compact table are kept.
The standard PNG omits the historical-pilot label.

Content-addressed PNGs, thumbnails and CSVs live under
`site/assets/home-impacts/<cutoff>-<signature>/`. Same-day retries reuse verified
assets. A generated raw-HTML include adds the compact card before the Home
Synopsis tab. Quarto explicitly copies its resources. Pre-upload checks compare
source inputs, source/rendered assets, matching cutoffs and card content after
benign Quarto formatting. Successful upload alone commits publication status.
No deletion or additional observation refresh is enabled.

## Local checks and commit

```r
source("scripts/test-home-impact-daily.R")
```

The offline suite covers source selection, partial/zero distinctions, year
boundaries, deduplication, asset reuse, tampering, success-only metadata and
existing synopsis/daily/deployment safeguards. A separate real Quarto fixture
verified the Home include and copied resources. No remote site was changed.

Commit/push the explicit list `scripts/home-impact-daily-files.txt` on
`codex/synopsis-impacts-staging`. No cache files or transfer bundle are needed.
The VM uses existing operational caches and its normal daily refreshes.

## Full staging daily run

After checking out the exact laptop commit in staging:

```bash
cd /home/crimmins/RProjects/SWClimateWatch-staging
bash -n scripts/test-home-impact-daily-staging.sh &&
bash scripts/test-home-impact-daily-staging.sh
```

The runner tests offline, then uses a private temporary configuration enabling
Home, synopsis and the accepted 42-gauge settings. It releases its setup lock
before calling the normal locking daily runner. Acceptance checks require a
fresh successful READY Home publication, matching synopsis, Streamflow/wildfire
checks and all four retained archive-year markers. Production HEAD/config and
staging config are checked unchanged. Only after all checks pass does it back
up staging.env and persist `SWC_HOME_IMPACTS=true` there. Production remains off.
A failed acceptance does not save the staging opt-in; any published partial
coverage remains explicitly labelled.

Review https://cales.arizona.edu/climate/watch-staging/ on Maps: 30-day dates,
counts, thumbnail/full PNG/download links, source coverage and narrow widths.
The isolated trial remains separate; review the actual Home page now.

Read-only completed-publication check (use the successful publication date):

```bash
cd /home/crimmins/RProjects/SWClimateWatch-staging
set -a
source /home/crimmins/.config/swclimatewatch/staging.env
set +a
export TZ=America/Phoenix
Rscript scripts/check-home-impact-daily.R YYYY-MM-DD
```

Production promotion remains separate after full daily and visual acceptance.
