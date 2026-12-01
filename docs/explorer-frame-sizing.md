# Explorer event frame sizing

December 1 local fix for the large grey area below Wildfire events and the
smaller gap beneath NWS hazards. This is implemented locally; staging and
production publication remain pending.

Wildfire reserved a fixed 1,700-pixel iframe without a height-report bridge.
The white embedded body could end before the frame, exposing its grey root
background. Hazards already reported height but added 24 pixels below main.

The embedded clients now measure the intrinsic `main` box and its outer margins,
observe that content, and report changes to their owning same-origin parent.
They do not use viewport or document scroll height, so shrinking works. The
parent clamps heights, authenticates the source frame/origin and suppresses
tiny changes. Animation-frame batching coalesces duplicate notifications;
zero measurements while a disclosure is hidden are ignored. Embedded roots
have a stable scrollbar gutter and transparent background. Main uses a flow
root so child margins are included in its measured size.

No data, date/period semantics, payloads, downloads or daily budgets change.
The existing publication builders copy these assets during the ordinary cached
render. No new historical map generation is required.

## Local checks and preview

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/test-explorer-frame-sizing.R")
source("scripts/preview-explorer-frame-sizing.R")
```

Preview: <http://127.0.0.1:8813/>. This is a read-only UI overlay on the already
built local connected Explorer and Wildfire/Streamflow caches. It serves the
six changed browser assets directly with no-cache headers, including when
cached HTML references versioned filenames. It neither rewrites accepted
release seals nor revalidates/rebuilds archive data for a CSS/bridge review.
Displayed dates reflect the existing local cache, not the VM's latest run.

The automated regression checks growth, shrink, duplicate notifications,
hidden frames and resize feedback guards for both actual child bridges.
Desktop and 430-pixel browser review checked zero matches, expanded/collapsed
Wildfire guidance, date changes and the boundary below NWS hazards. The
Wildfire help content remains fully visible and the grey block is absent.

Stop the preview with `httpuv::stopServer(frame_sizing_server)` or restart R.
Review locally, then include the asset fix in the next staging site publication
before promoting the accepted 42-gauge release to production.

## Commit and standard staging publication

The explicit file list stages only the six browser fixes, their local review
and verification tools, the opt-in pre-upload check and this guide. It leaves
unrelated work and the shared roadmap unstaged. Run each Command Prompt line:

```bat
cd C:\Users\Crimmins\RProjects\SWClimateWatch
git add --pathspec-from-file=scripts/explorer-frame-sizing-files.txt
git diff --cached --check
git diff --cached --stat
git commit -m "Size Explorer event frames to content and remove grey gaps"
git push origin codex/historic-monthly-pilot
git rev-parse HEAD
```

No data transfer is required. On the VM:

```bash
cd /home/crimmins/RProjects/SWClimateWatch-staging
(
  set -euo pipefail
  exec 9>/home/crimmins/.local/state/swclimatewatch-staging/daily.lock
  flock -n 9 || { echo "STOP: another staging job is running."; exit 1; }
  git stash push -m "Preserve staging generated changes before event frame sizing fix"
  test -z "$(git status --porcelain --untracked-files=no)"
  git fetch origin codex/historic-monthly-pilot
  read -r -p "Paste the laptop commit hash: " expected_commit
  test "$(git rev-parse FETCH_HEAD)" = "$expected_commit"
  git switch --detach "$expected_commit"
  test -f scripts/test-explorer-frame-sizing-staging.sh
  git log -1 --oneline
)
```

After the checkout succeeds:

```bash
bash -n scripts/test-explorer-frame-sizing-staging.sh &&
bash scripts/test-explorer-frame-sizing-staging.sh
```

The wrapper requires the accepted expanded42 staging configuration, holds its
daily lock for the full cached render and upload, and publishes only to the
standard staging destination without deletion. Before upload, its opt-in check
compares all six canonical assets with staged/rendered copies and validates
the hazard version manifest and the accepted 42-gauge timeline populations.
The normal site-only publication checks remain enabled. No permanent settings
are edited and no observation update is invoked.

After upload it rechecks source seals, both archive markers and the completed
flow/flood run, using the saved run date rather than requiring today's date.
The full daily run already passed; another daily download cycle is unnecessary
for this presentation change.

Review the [normal staging page](https://cales.arizona.edu/climate/watch-staging/pages/daily-explorer.html)
and [full-screen Explorer](https://cales.arizona.edu/climate/watch-staging/daily-explorer/).
Check zero/many matches, help expansion/collapse, filtering, dates, period
changes, table pagination and a narrow browser. Confirm that lower content
remains accessible and neither the large Wildfire gap nor the small hazard
gap returns. Production promotion is a separate step after visual acceptance.
