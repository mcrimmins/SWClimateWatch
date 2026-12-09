# Standard synopsis impact highlights and daily publication history

The accepted isolated trial now has an opt-in adapter for the standard Home
Synopsis tab and `pages/synopsis.html`. `SWC_SYNOPSIS_IMPACTS=true` adds cached
seven-day impact highlights and a seven-calendar-day publication menu. Default
behavior remains off; production promotion is a separate decision.

## Cached evidence and publication order

The existing workflow refreshes sources, stages the current Daily Explorer, then
stages the synopsis. The new adapter reads those staged report/hazard files and
the verified operational Streamflow/Wildfire release directories. It requests
no external data and does not load the local pilot dates or trial bundle.
Consumed report checksums and selected flow/fire release seals are checked;
input hashes are rechecked before publication. Stale/incomplete hazard and
wildfire refreshes are withheld instead of described as zero activity. Missing
impact sources produce explicit partial coverage while supported climate
content remains usable. No flood damage is inferred from high flow or warnings.

The existing precipitation, temperature and snow content and statistical
guards remain in place. At most three impact highlights carry links to dated,
immutable support documents with the exact report, gauge or incident records.
Date windows and coverage remain source-specific. No AI generation is added.

The impact introduction spells out the exact UTC start and end of the summary,
including the excluded ending time. Storm-report highlights show the recorded
event date and time, rather than the bulletin issuance time. Wildfire highlights
list the discovery dates present in the selected records; these are not assumed
to be first-report dates. Streamflow highlights name their separate USGS
daily-mean calendar date. Existing saved editions retain their original wording.

Daily history uses actual successful publications, not reconstructed pilot
pages. Staging prepares a content-addressed standalone synopsis and its support
references; rendering validates them before upload. Only after successful S3
publication does one success record commit both the climate comparison state
and the history catalog. Dry runs, validation failures, upload failures and
WAITING climate pages cannot advance that state. A recovery `.previous` success
record is retained. Missing/corrupt successful history is not silently rebuilt.

The catalog stores successful publication date/time, edition date, climate
cutoff, immutable resource paths and checksums. Each calendar date has one
displayed edition; a same-day re-publication replaces that catalog entry and
keeps prior immutable files. The menu displays the latest seven calendar dates,
with missing days explicitly labelled. Older resources are retained; no cleanup
is enabled. The first live staging publication starts a new history with one
entry, accumulating over subsequent days. The seven laptop reconstructions
remain in the separate trial and are not imported as earlier publications.

A new daily edition can require publication even if observation bytes are
unchanged. Same-day unchanged runs retain ordinary fingerprint behavior.
Successful publications with this feature disabled preserve the stored history
catalog, so temporarily disabling the panel does not erase it.

## Laptop tests and commit

In RStudio:

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/test-synopsis-impacts-daily.R")
```

The fixtures disable inherited live feature flags, credentials and notification
settings for the test process, then restore the caller environment. They use
fake sources/uploads and private temporary roots. No data request or deployment
is performed by these tests.

In Command Prompt, on `codex/synopsis-impacts-staging`:

```bat
cd /d C:\Users\Crimmins\RProjects\SWClimateWatch
git branch --show-current
git add --pathspec-from-file=scripts/synopsis-impacts-daily-files.txt
git diff --cached --check
git diff --cached --stat
git commit --only --pathspec-from-file=scripts/synopsis-impacts-daily-files.txt -m "Integrate synopsis impacts and successful daily publication history"
git push origin codex/synopsis-impacts-staging
git rev-parse HEAD
```

No transfer bundle or source cache transfer is needed. The VM uses its existing
operational caches and refreshes them in the normal full daily cycle. Keep the
earlier laptop stash saved.

Local checks cover the cache-only adapter, sealed-source tampering, zero/future
flow observations, adjacent wildfire year windows, failed/dry-run publication,
same-day retries, seven-day retention, disabled-feature preservation and the
ordinary publication/fingerprint guards. An observed laptop cache read took
1.28 seconds with zero requests; that laptop lacked current report/fire inputs
and correctly returned PARTIAL. It is not a complete VM workload measurement.
The final focused suite passed 303 assertions with no test failures or warnings;
the full staging runner passed Bash syntax checking. The inherited-staging
workflow regression suite also passed with caller environment restoration.

## VM checkout and full staging daily run

```bash
cd /home/crimmins/RProjects/SWClimateWatch-staging
(
  set -e
  read -r -p 'Paste the full laptop commit hash: ' expected_commit
  [[ "$expected_commit" =~ ^[a-f0-9]{40}$ ]] || { echo 'STOP: a full 40-character hash is required.'; exit 1; }
  exec 9>/home/crimmins/.local/state/swclimatewatch-staging/daily.lock
  flock -n 9 || { echo 'STOP: another staging job is running.'; exit 1; }
  git fetch origin codex/synopsis-impacts-staging
  test "$(git rev-parse FETCH_HEAD)" = "$expected_commit" || { echo 'STOP: branch tip differs from the laptop hash.'; exit 1; }
  git stash push -m 'Preserve staging tracked changes before standard synopsis integration'
  git diff --quiet
  git diff --cached --quiet
  git switch --detach "$expected_commit"
  test "$(git rev-parse HEAD)" = "$expected_commit"
  echo 'PASS: staging checkout matches the laptop.'
)
bash -n scripts/test-synopsis-impacts-daily-staging.sh && bash scripts/test-synopsis-impacts-daily-staging.sh
```

The runner uses a temporary configuration for the full staged daily cycle,
including expanded42, flood context, reports, hazards and wildfire. It checks a
fresh synopsis record, source/rendered current and saved content, success-only
catalog state, Streamflow/Wildfire checks and both archive-year markers. It
checks production HEAD/configuration before and after. Once every check passes,
it backs up staging.env and saves only the new synopsis opt-in there. Production
configuration/checkout/publication remain untouched. A failed run does not
enable the permanent staging opt-in.

Review:

- <https://cales.arizona.edu/climate/watch-staging/pages/synopsis.html>
- Home → Synopsis: <https://cales.arizona.edu/climate/watch-staging/>

Check current VM dates/coverage, linked evidence, unchanged climate sections,
new daily history and its missing-day labels. After a successful subsequent
staging publication, history should show the second day and preserve the first.

Read-only completed-run check (use the successful publication date if not today):

```bash
cd /home/crimmins/RProjects/SWClimateWatch-staging
set -a
source /home/crimmins/.config/swclimatewatch/staging.env
set +a
Rscript scripts/check-synopsis-impacts-daily.R YYYY-MM-DD
```

Production promotion remains pending user acceptance of the standard staging
synopsis and full daily run. Do not change production flags as part of this trial.
