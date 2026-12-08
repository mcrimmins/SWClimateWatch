# Reviewed tributary expansion: isolated staging trial

The staging review retains the existing 32 gauges and adds the ten eligible
candidates, for 42. Wet Beaver Creek and Rio Nambe remain excluded for stale or
missing observations. This does not change the operational roster or schedule.
The isolated trial reuses the accepted connected Explorer, wildfire, hazards,
reports and both archive years. It replaces only the trial's flow snapshot and
NOAA reference widget. The deferred wildfire/hazard blank-space fix is still
separate pending work; this release does not claim to resolve it.

## Selection review

The machine-readable record is `config/streamflow-expansion-review.csv`.
The prepared snapshot adds drainage area and distance to the nearest existing
gauge. Proximity is not a statistical correlation or nested-basin analysis;
these selections are geographic judgments, not proof of independent signals.

| Addition | Value and overlap | Interpretation |
| --- | --- | --- |
| Sabino | Small Catalina mountain basin; complements Santa Cruz mainstems | Historical USGS remarks identify domestic diversion; record gaps matter. |
| Rincon | Nearby separate foothill drainage; zero-heavy contrast with Sabino | No natural-flow certification from silence in station remarks. Preserve ties/zeros. |
| East Verde | Distinct Verde tributary alongside Oak/West Clear; larger exception | Historical transbasin imports documented; managed-flow context. |
| Aravaipa | Southeastern AZ tributary beyond San Pedro/Gila mainstems; larger exception | Upstream irrigation diversions documented. |
| Chevelon | Adds Little Colorado tributary coverage; larger exception | Chevelon Canyon Lake storage/regulation documented. |
| Rio Hondo near Valdez | Northern mountain headwater, unlike Rio Chama/Rio Grande mainstems | Historically above first diversion; no claim of verified undisturbed conditions today. |
| Tesuque | Separate southern Sangre de Cristo drainage and smaller basin | Historical upstream irrigation diversion despite the station name. |
| Rio Mora | Upper Pecos headwater versus middle/lower Pecos | Current regulation classification not established; winter/estimated data remain screened. |
| Rio Ruidoso | Southern mountain and community-impact context | Municipal diversions and postfire watershed change complicate historical interpretation. |
| Mogollon | Small Gila tributary versus Gila/San Francisco mainstems | Current regulation classification not established; do not label unregulated. |

Sources and the specific historical station-report editions are linked per row
in the review CSV. They establish documented influences, not a current water
rights or engineering audit. Relevant primary sources include
[AZ station remarks, 2003](https://pubs.usgs.gov/wdr/WDR-AZ-03-1/pdf/AZADR03.pdf),
[NM station summaries, 1988](https://pubs.usgs.gov/wri/1988/4228/report.pdf),
[East Verde remarks, 1974](https://pubs.usgs.gov/wdr/1974/az-74-1/report.pdf#page=184),
[Chevelon summary](https://pubs.usgs.gov/wri/1991/4041/report.pdf#page=89), and
[Ruidoso basin study](https://pubs.usgs.gov/sir/2014/5153/pdf/sir2014-5153.pdf).
[USGS's July 2025 Ruidoso field report](https://water.usgs.gov/alerts/item_2025-07-09_12%3A48%3A03.html)
documents postfire flooding. Daily means do not resolve instantaneous peaks,
and historical flow categories are not flood probabilities or causal attribution.

## Workload evidence

The user completed three warm live paired trials through November 29:
32 versus 42 requests; expanded times 22.36, 26.88 and 15.10 seconds; added
times 6.70, 13.01 and 2.70 seconds; approximately 330 KB per expanded refresh.
All were complete and passed the 60-second total/15-second-added gates. This is
Streamflow preparation timing, not total daily publication overhead.

Preparation validates those three CSVs and their per-gauge evidence against
the exact reviewed roster. No extra live trial is required for this cached
staging publication. The VM's current 32-gauge NOAA context is retained as
dated reference information; new-site references come from the verified seed.
All NOAA observation comparisons are withheld in this trial. A later operational
release must refresh the region-wide inventory and make daily validators,
budgets, rotation and timeline denominators consistently roster-aware.

## Laptop: RStudio

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/prepare-streamflow-expansion.R")
source("scripts/test-streamflow-expansion.R")
source("scripts/preview-streamflow-expansion.R")
source("scripts/export-streamflow-expansion.R")
View(read.csv("data/diagnostics/streamflow-expansion/snapshot/gauge-review.csv"))
```

The preview is on port 8812. The verified transfer bundle and its SHA256 sidecar
are under `data/diagnostics/streamflow-expansion/transfer/`. They contain only
public private-pilot caches, copied incremental states, accepted timing evidence
and the prepared snapshot. No API key, personal `.Renviron`, map archive or
operational release is included. Never transfer the key with the bundle.

## Laptop: Command Prompt

Run each line separately. The explicit list includes the preceding uncommitted
eligibility pilot, which this increment requires. Existing unrelated work is
left unstaged. The shared roadmap has other changes: review its diff separately
before choosing to include it.

```bat
cd C:\Users\Crimmins\RProjects\SWClimateWatch
git add --pathspec-from-file=scripts/streamflow-expansion-files.txt
git diff --cached --check
git diff --cached --stat
git commit -m "Prepare reviewed 42-gauge Streamflow expansion for isolated staging"
git push origin codex/historic-monthly-pilot
git rev-parse HEAD
ssh crimmins@10.222.142.128 "mkdir -p /home/crimmins/incoming"
scp data\diagnostics\streamflow-expansion\transfer\swc-streamflow-expansion.tar.gz data\diagnostics\streamflow-expansion\transfer\swc-streamflow-expansion.tar.gz.sha256 crimmins@10.222.142.128:/home/crimmins/incoming/
```

## VM: checkout and trial

The staging script locks the staging checkout, verifies/imports the bundle with
checksums and preserves replaced private pilot files. It checks the accepted
rendered Explorer against its published seal, then uploads only the isolated
trial prefix without deletion. It does not render or publish the standard site
and does not edit permanent environment settings. Production can continue.

```bash
cd /home/crimmins/RProjects/SWClimateWatch-staging
(
  set -euo pipefail
  exec 9>/home/crimmins/.local/state/swclimatewatch-staging/daily.lock
  flock -n 9 || { echo "STOP: another staging job is running."; exit 1; }
  git stash push -m "Preserve staging tracked changes before Streamflow expansion"
  test -z "$(git status --porcelain --untracked-files=no)"
  git fetch origin codex/historic-monthly-pilot
  accepted_commit=$(git rev-parse FETCH_HEAD)
  read -r -p "Paste the laptop commit hash: " expected_commit
  test "$accepted_commit" = "$expected_commit"
  git switch --detach "$accepted_commit"
  test "$(git rev-parse HEAD)" = "$accepted_commit"
  test -f scripts/test-streamflow-expansion-staging.sh
  git log -1 --oneline
)
```

After the checkout block succeeds, run:

```bash
bash -n scripts/test-streamflow-expansion-staging.sh &&
bash scripts/test-streamflow-expansion-staging.sh /home/crimmins/incoming/swc-streamflow-expansion.tar.gz
```

Review:
<https://cales.arizona.edu/climate/watch-staging/daily-explorer/streamflow-expansion-trial/>

Check all 42 gauges, management notes, hydrograph/CSV changes, zero/missing
distinctions, 7-/30-/90-day periods, state filters, timeline high-flow counts,
collapsed flood details and both retained archive years. Old dates outside the
retained 90-day flow window correctly show no Streamflow observations.
Rerun with `--cached` to reuse the imported snapshot. After acceptance, daily
workflow integration and production promotion are separate steps.
