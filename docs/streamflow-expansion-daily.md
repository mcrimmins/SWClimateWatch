# Expanded Streamflow: full standard staging daily run

Staging recovery: the initial full-run wrapper omitted `SWC_WILDFIRE=true`,
and the VM confirmed `wildfire_enabled=FALSE` in both connected releases.
Streamflow and NOAA publication passed at 42 gauges, but the old activity
context could remain on disk. The strict timeline check correctly rejected
its eligible-gauge counts. The corrected wrapper uses one shared settings
generator for temporary and permanent staging configuration, explicitly retaining
Wildfire (which owns rebuilding the shared activity context), NWS hazards and
storm reports. It also verifies the completed wildfire refresh. The expanded
workflow now rejects a disabled timeline owner before source requests, and a
count mismatch identifies the date/region and actual versus expected values.
Configuration and browser regressions pass locally; rerun the full staging
workflow after deploying this fix. No new cache transfer is required.

The accepted 42-gauge isolated review is now supported in the standard daily
workflow through the explicit `SWC_STREAMFLOW_NETWORK=expanded42` setting.
Unset/default `regional32` retains the production baseline. The original
`streamflow_network_sites()` remains the 32-gauge benchmark control; operational
updates use the active reviewed roster. Exact IDs, count, shared dates, source
seals and rendered gauges are checked under the rollout setting.

The USGS 14-day revision window, 60-request ceiling and 60-second warm-preparation
target remain. Rate limiting stops further source requests and retains a partial
status; incomplete/over-target expanded candidates cannot replace the release.
References/statistics and initial histories are seeded before the daily run.
No new background bootstrap/download schedule is introduced.

NOAA uses one regional observed inventory plus up to six rotating reference
requests for 42 sites (seven requests total). The 32-site default retains five
references plus one inventory. This keeps the reference rotation within seven
daily runs instead of stretching the existing seven-day cache policy to nine
days. Stale, unavailable and mismatched context retains the existing safeguards.

## Laptop checks and commit

No downloads or new export are required after the accepted isolated staging
trial. The VM already has the verified public cache package and incremental
states. In RStudio:

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/test-streamflow-expansion-daily.R")
```

In Command Prompt, run each line separately:

```bat
cd C:\Users\Crimmins\RProjects\SWClimateWatch
git add --pathspec-from-file=scripts/streamflow-expansion-daily-files.txt
git diff --cached --check
git diff --cached --stat
git commit -m "Integrate reviewed 42-gauge network into daily Streamflow workflow"
git push origin codex/historic-monthly-pilot
git rev-parse HEAD
```

The explicit list leaves unrelated pending work and the shared roadmap unstaged.

## VM checkout

```bash
cd /home/crimmins/RProjects/SWClimateWatch-staging
(
  set -euo pipefail
  exec 9>/home/crimmins/.local/state/swclimatewatch-staging/daily.lock
  flock -n 9 || { echo "STOP: another staging job is running."; exit 1; }
  git stash push -m "Preserve staging tracked changes before 42-gauge daily integration"
  test -z "$(git status --porcelain --untracked-files=no)"
  git fetch origin codex/historic-monthly-pilot
  read -r -p "Paste the laptop commit hash: " expected_commit
  test "$(git rev-parse FETCH_HEAD)" = "$expected_commit"
  git switch --detach "$expected_commit"
  test -f scripts/test-streamflow-expansion-daily-staging.sh
  git log -1 --oneline
)
```

## Configure the VM's USGS key privately

The key loaded in laptop RStudio does not reach the VM. The staging script
accepts an existing exported `USGS_API_KEY` from `staging.env` or this separate
private file. If it is not already configured, create/edit the private file:

```bash
mkdir -p /home/crimmins/.config/swclimatewatch
( umask 077; touch /home/crimmins/.config/swclimatewatch/usgs.env )
chmod 600 /home/crimmins/.config/swclimatewatch/usgs.env
nano /home/crimmins/.config/swclimatewatch/usgs.env
```

Add `USGS_API_KEY=your_actual_key`, save and exit. Do not put the key in a shell
command, Git, transfer bundle or chat. The script checks presence without
printing it, and adds a source reference to this file only in staging settings
after the full run passes. Production configuration is untouched.

## Full staging run

```bash
bash -n scripts/test-streamflow-expansion-daily-staging.sh &&
bash scripts/test-streamflow-expansion-daily-staging.sh
```

The wrapper first locks staging, tests safeguards and installs only missing
public USGS/statistics caches, missing new-site NOAA references and the ten
new gauge states. Existing state is retained if it is verified and at least as
recent; replaced private state is backed up. Existing 32-site state and source
releases are not seeded over. Missing imported inputs stop before the long run.

It then releases setup's lock for the normal runner, uses a temporary expanded
configuration, runs readiness and the complete daily publication, reacquires
the lock, and verifies:

- READY live 42-gauge refresh with the requested completed-day cutoff and no
  statistics/bootstrap requests in the daily path. Failed cached primary-series
  selection can make at most two series-metadata repair requests per run; these
  are counted in `metadata_repair_requests` and must account for every metadata
  request. The existing 60-request and 60-second limits still apply;
- the seven-request NOAA budget and no more than six reference refreshes;
- source/rendered release identity, all 42 gauge histories, combined collapsed
  flood section and both WY2025/WY2026 archive release markers;
- every daily AZ/NM/combined high-/low-flow count and eligible denominator from
  the actual published gauge rows, preserving missing/zero distinctions.

After all checks pass, the wrapper backs up `staging.env` and enables the
expanded roster there for later staging runs. It does not change production
checkout, production settings or the live production destination. A failure
before acceptance leaves the permanent staging roster unchanged; inspect the
log before rerunning. The run may already have published a staging candidate
before a post-publication check fails; never infer acceptance from upload alone.

Review the standard staging Daily Explorer, rather than the isolated trial:
<https://cales.arizona.edu/climate/watch-staging/daily-explorer/>

Logs: `/home/crimmins/.local/state/swclimatewatch-staging/logs/streamflow-expansion-daily-*.log`.
Reports: `data/diagnostics/streamflow-daily/workflow-status.csv` and
`data/diagnostics/streamflow-flood-daily/workflow-status.csv`.

To repeat read-only checks after a completed run (including after midnight):

```bash
cd /home/crimmins/RProjects/SWClimateWatch-staging
set -a
source /home/crimmins/.config/swclimatewatch/staging.env
set +a
export TZ=America/Phoenix
Rscript scripts/check-streamflow-daily.R --run-date YYYY-MM-DD
Rscript scripts/check-streamflow-flood-daily.R --run-date YYYY-MM-DD
Rscript scripts/check-streamflow-expansion-daily.R --run-date YYYY-MM-DD
```

Use the actual completed run's date. No extra live refresh is performed by
these checks. Production promotion follows a separate acceptance step.
