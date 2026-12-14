# Regional precipitation: Home and daily integration

December 14, 2026: the isolated staging snapshot was accepted. Standard Home
integration is opt-in through `SWC_REGIONAL_PRECIPITATION=true`. Production
promotion remains pending a full staging daily run and visual acceptance.

## Behavior and safeguards

The Maps tab receives a regional precipitation section before Synopsis,
alongside the existing climate maps and recent impact summary. Its embedded
viewer retains AZ, NM and combined-region selection, water-year/cool-season/
monsoon views, three ending years, reference mean/middle-50% band, date
inspection and CSV/latest-year PNG downloads. A full-screen link is provided.
Frame resizing verifies both message source and origin and rejects invalid
heights, preventing empty space below the embedded page.

Staging runs after the cached climate synopsis and uses its **READY cutoff**,
rather than the laptop snapshot or wall-clock date. Cached daily PRISM grids
are area weighted using the accepted native-grid method. At least 95% spatial
coverage is required daily; missing observations stop cumulative values.
Reference support requires at least 24 of the 30 seasons ending 1991–2020.
Missing current-season observations or insufficient reference support produce
PARTIAL coverage labels; the acceptance checker requires READY.

The reader is cache-only and makes zero additional source requests. Regional
summary chunks are retained per destination under
`data/diagnostics/regional-precipitation-daily/<destination-key>/summaries/cache/`.
The VM builds them from its own PRISM caches; no operational cache transfer is
required. First-run reference calculations can take longer than subsequent
builds. Source content, layer selection, geometry, masks and calculation code
invalidate affected summaries. Source revisions are therefore reflected.

Versioned viewer/CSV/PNG assets live in
`site/assets/regional-precipitation/<cutoff>-<signature>/`. Repeated identical
builds reuse verified assets. The workflow verifies source input checksums,
source/rendered files, Home content and the matching synopsis cutoff before
upload. Only a successful upload records the publication date and success
marker. Dry runs and failed validation do not record success. A destination's
first daily publication is due even when no other inputs changed. No deletion
or production opt-in occurs as part of staging testing.

## Laptop

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/test-regional-precipitation-daily.R")
```

The offline suite includes region/season calculations, missing/zero/gap guards,
source/rendered tampering, cutoff mismatch, idempotent Home insertion, verified
asset reuse, success-marker ordering and existing Home/synopsis/deployment
regressions. It restores inherited environment flags.

A local fixture using the real cached grids returned READY through November 3,
2026, reused all 520 regional chunks, and staged in 46.81 seconds with zero
requests. Real Quarto rendering verified copied resources, the Home fragment
and the success marker in an isolated diagnostic directory. This is laptop
evidence, not a VM runtime estimate or a staging daily-run acceptance.

Commit and push only `scripts/regional-precipitation-daily-files.txt`. There is
no new seed bundle and no cache file transfer. The accepted static trial stays
separate from the standard Home integration.

## Full VM staging daily cycle

After checking out the exact laptop commit in the staging checkout:

```bash
bash -n scripts/test-regional-precipitation-daily-staging.sh &&
bash scripts/test-regional-precipitation-daily-staging.sh
```

The runner uses the existing private USGS key and a temporary staging
configuration, keeping all accepted 42-gauge/wildfire/synopsis/Home settings
enabled. It runs the normal locking daily workflow, requires a fresh regional
staging record, validates successful current-day publication and existing
products, and checks all four retained archive markers. Production HEAD and
configuration are checked unchanged. Only after every acceptance check passes
does it back up `staging.env` and persist the new regional opt-in there.
Failures do not save that opt-in; inspect the reported status before retrying.

Review `https://cales.arizona.edu/climate/watch-staging/` on the actual Maps tab:
current cutoff, all region/season/year selectors, date details, frame sizing,
full-screen/CSV/PNG links, narrow layout and unchanged existing Home content.

Read-only completed-run check under the existing staging configuration:

```bash
set -a
source /home/crimmins/.config/swclimatewatch/staging.env
set +a
export TZ=America/Phoenix
Rscript scripts/check-regional-precipitation-daily.R YYYY-MM-DD
```

Use the successful publication's Phoenix date. Publish to production only
after separate explicit acceptance and promotion instructions.
