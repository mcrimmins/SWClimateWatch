# Seven-day Home impact maps: local pilot

## Shareable static figures

The user accepted the isolated staging trial. Standard Home/daily integration
is now prepared for a full staging daily run; see [workflow and checks](home-impact-daily.md).
The historical pilots below remain independent review tools.

The companion static pilot uses trailing **30-day** windows and exports a compact
2400 by 1800 pixel PNG per cached case,
with two county/state-outline maps, storm-report type counts, a wildfire
discovery/size summary, exact reporting windows, coverage and source notes.
It uses packaged map boundaries and no online basemap tiles. The preview page
offers the PNG and summary CSV downloads. Existing interactive files are kept.
The figure has a short reporting-period line, a coverage line and a two-line
footer. Detailed interpretation is collapsed on the preview page.
Flash flood, flood and rainfall have separate map/table colors; report labels
use plain-language names. The wildfire table shows discovery count, AZ/NM
counts and largest reported size, adding missing-size/location rows only when
needed.
The 30-day figures recompute counts from the cached source records, rather than
relabeling seven-day totals. They retain the review endpoints and check the
entire preceding 30-day interval. The interactive comparison remains seven-day.

After building/validating the interactive pilot, run:

```r
source("scripts/test-home-impact-static-pilot.R")
source("scripts/build-home-impact-static-pilot.R")
source("scripts/validate-home-impact-static-pilot.R")
source("scripts/preview-home-impact-static-pilot.R")
read.csv("data/diagnostics/home-impact-static-pilot/build-summary.csv")
```

Outputs stay in `data/diagnostics/home-impact-static-pilot`. Validation checks
input/output hashes and replays summary tables against the accepted cached
records. Static rendering needs ggplot2, maps and ragg, already used locally.
Partial-coverage examples are labelled on the PNG itself. A future Home release
can use the local `home-preview.html` layout: each historical case has a compact
960 by 720 thumbnail linked to the 2400 by 1800 PNG, readable count highlights,
coverage and download/Explorer links. The preview script opens that page; the
full-size gallery remains at `index.html`. Static thumbnail generation uses the
same plotting code, so colors, counts and tables agree. Stable map
catalog URLs and daily publication are separate staging work, not enabled here.

## Isolated staging trial

The user accepted the local 30-day figures and compact Home layout. The trial
exports only two public HTML pages, the full-size/thumbnail PNGs and summary
CSVs, plus a commit-bound checksummed manifest. No RDS models, raw caches,
input-checksum files or local build paths are transferred. Browser Explorer
links point to staging. The existing Home page and daily workflow stay intact.

Test locally before committing:

```r
source("scripts/test-home-impact-static-pilot.R")
source("scripts/test-home-impact-staging.R")
source("scripts/validate-home-impact-static-pilot.R")
```

On `codex/synopsis-impacts-staging`, commit/push the explicit selection in
`scripts/home-impact-staging-files.txt`. Then export in RStudio:

```r
source("scripts/export-home-impact-staging.R")
```

Transfer these two files to `/home/crimmins/incoming/`:

- `data/diagnostics/home-impact-transfer/swc-home-impact-trial.tar.gz`
- `data/diagnostics/home-impact-transfer/swc-home-impact-trial.tar.gz.sha256`

The VM must check out the exact laptop commit before running:

```bash
cd /home/crimmins/RProjects/SWClimateWatch-staging
bash -n scripts/test-home-impact-staging.sh &&
bash scripts/test-home-impact-staging.sh /home/crimmins/incoming/swc-home-impact-trial.tar.gz
```

The guarded runner locks staging, validates/imports regular files into a private
content-addressed release, checks local counts and references, uploads without
deletion and updates only the isolated review entry point. It verifies production
HEAD/configuration and staging configuration are unchanged. No source requests,
full daily run or Quarto render is needed. Review:
https://cales.arizona.edu/climate/watch-staging/impact-summary-trial/

Check all three cases, full-size/download links, colors/labels, narrow-screen
layout and partial coverage. Home integration and automatic 30-day summary
updates require a later accepted increment.

## Interactive comparison

This standalone Home-page concept uses the cached sources already reviewed in
the synopsis pilot. It does not modify Home, production, staging or daily jobs.
It selects an active storm-report window and a lower-report comparison from
the available Explorer caches, plus a controlled partial-coverage example that
omits one UTC-day file in memory. No original cache is changed.

Run from the project root in RStudio:

```r
source("scripts/test-home-impact-maps-pilot.R")
source("scripts/build-home-impact-maps-pilot.R")
source("scripts/validate-home-impact-maps-pilot.R")
source("scripts/preview-home-impact-maps-pilot.R")
root <- "data/diagnostics/home-impact-maps-pilot"
read.csv(file.path(root, "case-summary.csv"))
read.csv(file.path(root, "build-summary.csv"))
```

The test script locates Node using the existing Streamflow test helper, including
the local test-tools directory, standard installations and the Codex runtime.
It honors `options(swc.streamflow.node="C:/path/to/node.exe")` when an explicit
path is needed; changing RStudio's PATH is not required. The R tests also exercise
the existing synopsis source-selection safeguards. Sources can be overridden
with `options(swc.home.impacts.sources=impact_synopsis_sources())` after sourcing
the module; `swc.home.impacts.output` selects a directory under data/diagnostics.
No cache preparation or download is part of this pilot.

Compare two small maps with a combined map and selectable layers. Storm-report
type filtering includes an All types reset. Both collapsed tables select linked
record details; external source links are HTTPS-only. Explorer links open the
appropriate archive/current page but do not preset the date/period controls.
Map counts include records without coordinates and disclose unmapped counts.
Locations are not clipped to the current browser map extent.

The seven-day interval matches precipitation-map noon-UTC endpoints and is
half-open. AZ/NM WF discoveries are deduplicated using the existing synopsis
selection; RX and carry-in fires are excluded. Fire symbols show latest reported
size classes, not period burned area. Missing out dates do not establish ongoing
burning. Storm-report density is not a severity ranking or complete inventory.

The preview runs at `http://127.0.0.1:8820/` using servr, rather than a file URL,
so browser tile requests can send a valid HTTP referrer. Stop it with
`home_impact_maps_server$stop_server()` when finished. A different preview
on the same port is rejected rather than silently reused.

The HTML embeds bounded example records and uses local Leaflet assets. Opening
the preview requests OpenStreetMap base tiles for the visible layout only;
cached observation data require no browser fetches. Build/validation make zero
network requests. Browser testing of layout, narrow screens, selection and map
loading remains part of local visual acceptance; logic tests are not a measured
browser rendering benchmark.

Validation checks input/output SHA-256 hashes and replays source selection,
counts, windows and exact UTF-8 HTML. Build summary records source bytes read,
static output bytes and elapsed time; these are local observations, not a VM
daily-update forecast. A public pilot release would require separate staging
packaging and browser review before operational integration.
