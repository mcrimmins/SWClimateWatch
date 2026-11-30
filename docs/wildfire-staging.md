# Wildfire events — isolated staging trial

Prepared November 30, 2026. The trial uses the VM's accepted rendered connected
Explorer, both archive years, existing PRISM/weather/event assets and its
accepted Streamflow/flood snapshot. It uploads only a separate
`daily-explorer/wildfire-trial/` prefix. No full site render, archive-map copy,
production operation, permanent environment change or automatic wildfire update
is part of this procedure.

November 30 correction: the first trial reused legacy connected-page markup
that omitted the hazard timeline controller and row-label wrapper. Passing
wildfire count checks did not establish that the full timeline UI was present.
The builder now normalizes each frame to the reviewed two-event-row layout,
explicitly copies the current report/hazard timeline JavaScript and CSS into
the trial, verifies those assets against the checkout, and requires all layout
hooks on every current/archive page. Existing hazard payloads are required
before building; no hazard data are invented or downloaded by this repair.
The regression fixture reproduces the old staging markup and checks its upgrade.
Rerun the staging runner with `--cached` after committing/pulling the correction;
no new transfer bundle is needed.

## Laptop: R

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
options(swc.wildfire.download = FALSE,
        swc.wildfire.rebuild_inputs = FALSE)
source("scripts/test-wildfire-staging.R")
source("scripts/test-daily-explorer-wildfire.R")
source("scripts/export-wildfire-staging.R")
```

The already prepared seed has 206 files and is about 5.5 MB compressed. It
contains only `data/raw/wildfire-pilot` and the reviewed derived wildfire input
viewer. It excludes PRISM, weather, streamflow caches, both Explorer archives,
credentials and production state. Keep the `.sha256` sidecar with it. Import
verifies the whole archive and every file, rejects links/unsafe paths and
preserves differing files already on the VM.

## Laptop: terminal

Run these as individual lines in Command Prompt or PowerShell; no continuation
characters are needed. Review the staged list before committing.

```text
cd C:\Users\Crimmins\RProjects\SWClimateWatch
git add .gitattributes R/wildfire-pilot.R R/wildfire-explorer.R R/wildfire-staging.R scripts/assess-wildfire-sources.R scripts/benchmark-wildfire-pilot.R scripts/build-wildfire-pilot.R scripts/preview-wildfire-pilot.R scripts/test-wildfire-pilot.R scripts/build-daily-explorer-wildfire.R scripts/preview-daily-explorer-wildfire.R scripts/test-daily-explorer-wildfire.R scripts/export-wildfire-staging.R scripts/import-wildfire-staging.R scripts/build-wildfire-staging.R scripts/check-wildfire-staging.R scripts/test-wildfire-staging.R scripts/test-wildfire-staging.sh scripts/wildfire-assets docs/wildfire-pilot.md docs/daily-explorer-wildfire-local.md docs/wildfire-staging.md tests/wildfire-model.cjs tests/wildfire-explorer-controls.cjs tests/wildfire-explorer-data.cjs tests/testthat/test-wildfire-pilot.R
git diff --cached --stat
git diff --cached --check
git commit -m "Prepare wildfire events and consistent Explorer layout for staging"
git push origin codex/historic-monthly-pilot
git rev-parse HEAD
ssh crimmins@10.222.142.128 "mkdir -p /home/crimmins/incoming"
scp data\diagnostics\wildfire-transfer\swc-wildfire-seed.tar.gz data\diagnostics\wildfire-transfer\swc-wildfire-seed.tar.gz.sha256 crimmins@10.222.142.128:/home/crimmins/incoming/
```

Unrelated cleanup, weather pilots, generated product pages and the existing
roadmap edits are not included by that explicit file list. Commit roadmap
changes separately after reviewing their mixed content. Data packages are
transferred, not committed.

## VM: dedicated staging checkout only

This may run while production works in its separate checkout. It obtains the
staging lock, not the production lock. A simultaneous staging daily run causes
a clear stop. The checkout block below preserves all tracked local edits while
leaving untracked files in place. Do not pop these generated-page stashes over
the newly checked-out source; regular builds regenerate those files.

```bash
cd /home/crimmins/RProjects/SWClimateWatch-staging
(
  set -euo pipefail
  expected_commit=PASTE_LAPTOP_COMMIT_HASH_HERE
  [[ "$expected_commit" =~ ^[0-9a-f]{40}$ ]] || { echo 'STOP: replace expected_commit with the laptop hash.'; exit 1; }
  exec 9>/home/crimmins/.local/state/swclimatewatch-staging/daily.lock
  flock -n 9 || { echo 'STOP: another staging job is running.'; exit 1; }
  git fetch origin codex/historic-monthly-pilot
  test "$(git rev-parse FETCH_HEAD)" = "$expected_commit"
  git stash push -m "Preserve staging tracked changes before wildfire trial"
  test -z "$(git status --porcelain --untracked-files=no)"
  git switch --detach "$expected_commit"
  test "$(git rev-parse HEAD)" = "$expected_commit"
  git log -1 --oneline
  test -f scripts/test-wildfire-staging.sh
)
```

Confirm that the block prints the intended commit and script exists before
continuing:

```bash
cd /home/crimmins/RProjects/SWClimateWatch-staging
bash -n scripts/test-wildfire-staging.sh && bash scripts/test-wildfire-staging.sh /home/crimmins/incoming/swc-wildfire-seed.tar.gz
```

Node is located through the existing helper (including `/usr/bin/node-22`).
If the VM's retained Explorer ends later than the seed, the builder reuses
historical raw caches and requests missing wildfire fields only, within the
60-request limit per attempt. Failed downloads retain raw checkpoints; rerun
the same command to resume. No USGS, PRISM, CORe, hazard or storm-report refresh
runs. The trial uses the VM's accepted source dates, not the laptop's October 5
current cutoff.

The script validates the rendered connected release before building and compares
its seal with the staging S3 copy before uploading. If those differ, stop and
complete/review the regular staging publication; this trial does not repair or
publish the standard site. Existing local trial folders are renamed with a
timestamp on retry; no release or backup is deleted. Upload uses revalidation
cache headers and no deletion, with the shell index uploaded last.

Logs: `/home/crimmins/.local/state/swclimatewatch-staging/logs/wildfire-staging-*.log`.

## Review and acceptance

Open <https://cales.arizona.edu/climate/watch-staging/daily-explorer/wildfire-trial/>.
Check current conditions and both WY2025/WY2026 archives, short/long timelines,
row labels, hover details, centered 7/30-day display grids, region/timing
changes, wildfire activity/type/size filters and section jumps. Product headings
should share formatting and retain accurate secondary date/region context.
Streamflow, flood snapshots and other product summaries keep their accepted
endpoint and missing-data behavior.

Rerun checks without download or upload:

```bash
cd /home/crimmins/RProjects/SWClimateWatch-staging
Rscript scripts/check-wildfire-staging.R
```

After visual acceptance, a separate increment will integrate the standard
staging Explorer and design/benchmark incremental daily wildfire updates before
production promotion. Today's production run is independent of this trial.
