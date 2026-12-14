# Regional precipitation progression: local pilot

December 14, 2026. Cached-data review only; no daily workflow, staging or
production changes and no source requests.

Run in RStudio from the project root:

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/test-regional-precipitation-progression.R")
source("scripts/build-regional-precipitation-progression.R")
source("scripts/validate-regional-precipitation-progression.R")
source("scripts/preview-regional-precipitation-progression.R")

root <- "data/diagnostics/regional-precipitation-progression"
read.csv(file.path(root, "build-summary.csv"))
read.csv(file.path(root, "coverage.csv"))
```

The test script uses the existing project Node finder, including the configured
`swc.streamflow.node` option. The preview opens the local HTML in an interactive
R session. It includes region, season and ending-year selectors, hover/date
inspection, downloadable curve CSVs and nine latest-year PNG figures.
Choose ending year **2026** to review a completed monsoon; the default 2027
monsoon has not started at the laptop's November 3, 2026 cached cutoff.

## Coverage and interpretation

- Arizona, New Mexico and the combined region use fixed, native PRISM grid
  masks and cell-area weights. The combined value weights all cells across
  both states, rather than averaging the two state values equally.
- Water year: October 1–September 30. Cool season: October 1–March 31.
  Monsoon: June 15–September 30, matching existing station views.
- Reference: 30 whole seasons **ending in 1991–2020**. Water-year and cool-season
  inputs therefore begin in October 1990. These are seasonal daily calculations,
  rather than the existing calendar-year monthly normal products.
- The reference mean and middle-50% band come from cumulative regional histories,
  requiring at least 24 supported seasons at each point. The band describes
  historical variability and is not a forecast interval.
- Each daily regional mean requires valid precipitation over at least 95% of
  the region. Missing days stop the cumulative curve. Future dates remain
  unavailable; the reference continues to season end for context.
- February 29 contributes to cumulative totals. The shared month/day display
  omits a separate February 29 point; March 1 includes its precipitation in leap
  years. The regional daily CSV retains February 29 explicitly.

The default ending years are the current cached water year and preceding two.
For another local review, set before building:

```r
options(swc.regional.progression.years = c(2025L, 2026L, 2027L))
```

## Local workload and safeguards

The first laptop build read 520 cached source files (about 647 MB), took
164.97 seconds and made zero requests. All nine views had 30 supported reference
seasons throughout. A repeat build reused all 520 summaries and took 68.94
seconds, including input hashing, curve generation and figures. These are local
observations, not VM runtime estimates.

Small per-source regional summaries are retained under the output `cache/`
directory. Interrupted builds can reuse verified completed chunks. Source
content, selected layers, geometry, weights and calculation changes invalidate
the relevant summaries. Build reports distinguish newly computed and reused
files. There is no cache deletion or source modification.

Validation checks input and output hashes, reconstructs every displayed curve,
and independently compares regional weighted means with three cached daily
grids, including February 29. Regression tests cover unequal state areas,
missing/zero values, spatial coverage, season boundaries, leap years, future
dates and cumulative reference quantiles. Node tests cover chart gaps and CSV
formatting. These checks do not replace visual review of the local page.

Before staging, review all regions and seasons, the season-to-date curves,
completed monsoon, date inspection and exports. Daily workflow integration and
publication remain separate future steps.

## Isolated staging snapshot

The staging trial publishes at
`https://cales.arizona.edu/climate/watch-staging/regional-precipitation-trial/`.
It carries the reviewed laptop cutoff rather than refreshing sources or replacing
the standard Home page. Automatic daily integration is not enabled.

Commit only the explicit list `scripts/regional-precipitation-staging-files.txt`.
After committing, run in RStudio:

```r
source("scripts/test-regional-precipitation-staging.R")
source("scripts/validate-regional-precipitation-progression.R")
source("scripts/export-regional-precipitation-staging.R")
```

Transfer these two files to `/home/crimmins/incoming/` on the VM:

- `data/diagnostics/regional-precipitation-transfer/swc-regional-precipitation-trial.tar.gz`
- `data/diagnostics/regional-precipitation-transfer/swc-regional-precipitation-trial.tar.gz.sha256`

The bundle contains regional daily summary data, reference/display curves,
coverage/workload tables, HTML/JavaScript and nine PNGs. No raw PRISM grids,
operational caches, keys or laptop paths are transferred. The 520 local regional
cache chunks stay on the laptop. The export refuses uncommitted selected files
and validates the local raster provenance before packaging.

On the staging checkout at the exact exported commit:

```bash
bash -n scripts/test-regional-precipitation-staging.sh &&
bash scripts/test-regional-precipitation-staging.sh \
  /home/crimmins/incoming/swc-regional-precipitation-trial.tar.gz
```

The runner holds the staging daily lock, verifies the exact staging destination
and state, tests offline, checks bundle paths/checksums and commit, and
reconstructs every curve/reference band and the embedded HTML from the portable
daily CSV. It checks the browser script against the VM commit. Private releases
are preserved under content-addressed directories; only the trial prefix is
uploaded, without deletion. The trial entry is uploaded after the release is
verified. Production checkout and both permanent configurations are checked
unchanged. A running staging job causes a clean stop; wait and retry.

For visual acceptance, check all regions and seasons, completed ending-year
2026 monsoon and current ending-year 2027, pointer/date-slider details, CSV
downloads, PNG links, missing coverage and narrow-screen layout. The VM validates
the reviewed regional snapshot; independent raw-grid spot checks are performed
on the laptop before export. A standard daily-workflow test follows separately
if this isolated trial is accepted.

December 14 update: the user accepted the isolated trial. Standard Home and
daily-workflow integration is now prepared for a full staging daily test; see
[daily integration and acceptance](regional-precipitation-daily.md). The snapshot
trial instructions above remain available for reproducing that separate review.
