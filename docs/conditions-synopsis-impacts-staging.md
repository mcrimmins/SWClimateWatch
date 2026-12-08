# Isolated synopsis impact/history staging trial

This transfers a portable browser release of the accepted local synopsis,
supporting pages/maps and seven saved history dates. It publishes only
`watch-staging/synopsis-impact-trial/`, in a content-addressed release directory
with an entry pointer updated last. It does not change the standard synopsis,
Home page, daily flags, success markers, source caches or production publication.

No raw/processed PRISM, SNODAS, USGS, storm-report, hazard or wildfire cache
transfer is required. Original laptop-only paths and RDS build files are not
published. The exporter first runs full local evidence validation; the VM checks
the portable manifest, file hashes, relative links, seven-date history and
matching commit, without recomputing climate summaries or requesting sources.
All seven saved pages remain labelled retrospective local reconstructions.

## Laptop

Use Windows Command Prompt for Git commands. Create a new development branch;
the earlier unfinished stash remains saved.

```bat
cd /d C:\Users\Crimmins\RProjects\SWClimateWatch
git switch -c codex/synopsis-impacts-staging
```

In RStudio, test and refresh the accepted browser release/checksums:

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/test-synopsis-impacts-staging.R")
source("scripts/build-synopsis-impacts-integration.R")
source("scripts/validate-synopsis-impacts-integration.R")
```

Back in Command Prompt, stage only the selected synopsis files and inspect:

```bat
git add --pathspec-from-file=scripts/synopsis-impacts-staging-files.txt
git diff --cached --check
git diff --cached --stat
git commit --only --pathspec-from-file=scripts/synopsis-impacts-staging-files.txt -m "Prepare synopsis impact highlights and saved history for isolated staging"
git push -u origin codex/synopsis-impacts-staging
git rev-parse HEAD
```

Then export in RStudio **after committing**, so the bundle records that commit:

```r
source("scripts/export-synopsis-impacts-staging.R")
```

Transfer these two files to `/home/crimmins/incoming/` using the existing SSH
connection/SFTP profile:

- `data/diagnostics/synopsis-impacts-transfer/swc-synopsis-impacts-trial.tar.gz`
- `data/diagnostics/synopsis-impacts-transfer/swc-synopsis-impacts-trial.tar.gz.sha256`

Using the VM address from the previous transfers, in Command Prompt:

```bat
ssh crimmins@10.222.142.128 "mkdir -p /home/crimmins/incoming"
scp data\diagnostics\synopsis-impacts-transfer\swc-synopsis-impacts-trial.tar.gz data\diagnostics\synopsis-impacts-transfer\swc-synopsis-impacts-trial.tar.gz.sha256 crimmins@10.222.142.128:/home/crimmins/incoming/
```

The exporter preserves any earlier bundle before creating a replacement.

## VM checkout

Use the full laptop hash printed above. This block prompts for it rather than
containing a placeholder that could silently stop a script.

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
  git stash push -m 'Preserve staging tracked changes before synopsis impact trial'
  git diff --quiet
  git diff --cached --quiet
  git switch --detach "$expected_commit"
  test "$(git rev-parse HEAD)" = "$expected_commit"
  echo 'PASS: staging checkout matches the laptop; existing tracked changes are preserved.'
)
```

Do not restore the VM stash during the trial. Untracked generated files are
left in place. Stop if checkout reports any conflict.

## VM import and isolated upload

```bash
cd /home/crimmins/incoming
sha256sum -c swc-synopsis-impacts-trial.tar.gz.sha256
cd /home/crimmins/RProjects/SWClimateWatch-staging
bash -n scripts/test-synopsis-impacts-staging.sh && bash scripts/test-synopsis-impacts-staging.sh /home/crimmins/incoming/swc-synopsis-impacts-trial.tar.gz
```

The runner holds the staging daily lock, rejects production destinations and
state directories, verifies archive paths/types/size, retains prior imports,
uploads only the isolated trial without deletion, checks its uploaded manifest,
then updates the trial index. Production HEAD/configuration hashes are checked
before and after; no production checkout, configuration or S3 prefix is written.

Review: <https://cales.arizona.edu/climate/watch-staging/synopsis-impact-trial/>

Check the active/winter/latest examples, supporting links, shorter impact
coverage and all seven history pages. A cached re-upload uses:

```bash
bash scripts/test-synopsis-impacts-staging.sh --cached
```

Successful testing does not integrate the standard synopsis or enable automatic
history capture. That later increment must save actual published snapshots
after successful publication, with publication time and data cutoff recorded.
The current laptop reconstructions must not be represented as earlier published
synopses. Keep the transfer bundle and imported release through acceptance.

December 8 local checks: 90 assertions passed across the evidence, history and
portable-transfer tests; the shell runner passed Bash syntax checking. The real
portable release validated 90 browser files, seven saved dates and 9,428,292
uncompressed bytes. A full-size archive/import round trip passed without source
caches; its compressed size was about 7.57 MB. VM execution, AWS upload and
staging visual acceptance have not been performed from the laptop.
