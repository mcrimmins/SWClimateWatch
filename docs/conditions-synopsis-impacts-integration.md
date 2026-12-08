# Combined synopsis: local integration review

This diagnostic preview adds the reviewed impact highlights to a local copy of
the existing deterministic synopsis. Production templates, site files, daily
settings, successful-publication markers and the earlier saved stash are not
changed. No source downloads or AI calls are performed.

Run from the project root in RStudio:

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/test-synopsis-impacts-integration.R")
source("scripts/build-synopsis-impacts-integration.R")
source("scripts/validate-synopsis-impacts-integration.R")
source("scripts/preview-synopsis-impacts-integration.R")

root <- "data/diagnostics/synopsis-impacts-integration"
read.csv(file.path(root, "case-summary.csv"))
read.csv(file.path(root, "build-summary.csv"))
read.csv(file.path(root, "history.csv"))
```

The accepted impact pilot must already exist and pass validation. If its input
checksums changed, rebuild and validate it first with the commands in
[the evidence pilot guide](conditions-synopsis-impacts-pilot.md).

The index links to the active and quieter storm-report examples and, by
default, the latest date supported by all five cached climate grids. Every page
uses the same cutoff for climate and impact evidence. The latest-date example
allows review with locally available snow-season context; impact coverage may
be shorter than climate coverage. It is never filled from a different date.
Set `options(swc.synopsis.integration.latest = FALSE)` to review only the two
accepted impact cases; reset to `TRUE` to restore the extra example.

The existing precipitation, temperature and water-year bullets remain intact.
A separate “Reported extremes and impacts” section contains at most three
highlights. Source-specific observation windows, unavailable sources and
provisional/retrospective evidence stay explicit. The broader reading guidance
retains the original snow coverage/inactive-season descriptions. No matching
snow summary is invented for an old date lacking cached observations.

Each page links to its unchanged climate-only baseline and the impact evidence
tables. Numerical climate claims retain their original support pages, with
relative links adjusted for the copied directory. Impact support links open the
matching date and candidate in the locally copied evidence review. External
Explorer links remain year-level navigation, not invented preset-date URLs.

Outputs are confined to `data/diagnostics/synopsis-impacts-integration/`:

- `index.html`: review-date navigation.
- `cases/DATE/synopsis.html`: combined local copy.
- `cases/DATE/baseline/`: existing climate builder output and evidence.
- `impacts/`: a separately validated copy of the impact evidence release.
- `case-summary.csv`: matching dates and per-source support.
- `input-checksums.csv` / `release-checksums.csv`: input and output integrity.

Validation replays the impact facts and selection, verifies recorded original
inputs and all generated files, enforces matching cutoffs and seven-day impact
windows, reconstructs the combined HTML from its baseline, checks climate
support pages, and rejects future snow endpoints. The original climate builder
continues to enforce its own statistical/coverage and support-map rules.

The first run may calculate small cached-grid summaries and render a supporting
seven-day temperature map inside this review directory. Later runs reuse the
existing baseline caches when their signatures match. These local timings do
not establish daily workflow overhead; no integration into the live publisher
is enabled. The static preview opens directly without a local server.

## Seven-day saved history

The local index and each current review page now link to the seven consecutive
synopsis data dates ending at the latest shared cached climate date. This is
anchored to local data availability, not the laptop's current calendar date.
Dates without the required cached climate inputs remain labelled unavailable;
older dates are not substituted to make up a list of seven.

An initial retrospective build creates self-contained copies under
`history/YYYY-MM-DD/`, including climate support pages/maps and matching impact
evidence. Each copy records its data date and capture time, and is explicitly
labelled a local reconstruction, not a previously published daily synopsis.
Subsequent builds verify and reuse saved copies without overwriting them when
source data or the working template change. Earlier saved dates are retained;
navigation displays the current seven-date window. No automatic history
deletion is implemented.

The existing climate builder can produce a seven-day summary from cached daily
inputs even when a precomputed monthly/water-year summary is missing; the latter
stays unavailable. Snapshots keep their own evidence resources so they do not
silently refer to a later regenerated review. Checksum failures stop reuse.

The first history build may take longer to summarize six additional dates.
Later builds reuse saved history and build only current review cases. Set
`options(swc.synopsis.integration.history.days = 0L)` to disable history for a
local comparison; reset to `7L` to restore it. This does not delete saved pages.

When daily publication is integrated in a later staging increment, distinguish
publication date from data cutoff and retain snapshots only after successful
publication. Local reconstructed history is not evidence of earlier publication
or a change to the production success marker.

December 8 history checks: 69 focused assertions passed; seven snapshots for
October 28–November 3 were saved and validated, including 314 local links and
fragment targets. A repeated real-cache build reused all seven saved snapshots
without changing their files. Initial additional-date reconstruction took
99.7 seconds; the subsequent build took 35.25 seconds, with zero source requests.
Saved snapshots/support occupied 7,531,718 bytes on this laptop. These are local
measurements and do not include any production retention rollout.

December 8 laptop checks: 51 focused assertions passed. All three real cached
dates passed integration validation and retained climate support. The first
combined build took 158.75 seconds; a cached rebuild took 28.44 seconds, both
with zero source requests. January 3 has supported cached snow, while September
30 is outside the snow monitoring season. November 3 has cached snow context
but incomplete report/hazard/wildfire coverage, which remains explicitly shown.

Review the placement and wording, the quieter-period caveats, snow context and
incomplete impact coverage before selecting a staging increment. Restore none
of the unfinished stash as part of this review.
