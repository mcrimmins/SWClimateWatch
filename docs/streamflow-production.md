# Streamflow and flood context: production promotion

The combined release passed the November 28 staging daily run and November 29
completed-run review: 32 gauges, 29 NOAA matches, 22 threshold sites, 18 impact
sites, one collapsed section, 25 current/archive views, 730 completed-year dates
and matching source/rendered seals. NOAA refreshed with one request in 2.93 s.
User visual staging approval was given November 29. Production promotion is
authorized; the production run and visual confirmation remain outstanding.

## Verified staging-to-production seed

Use `scripts/export-streamflow-production.R` in the dedicated staging checkout,
under the staging lock and staging environment. It verifies both source
releases, completed live READY status, the rendered connected release and both
archive years before packaging:

- Public USGS observation/statistics caches and the 32 gauge state/checksum pairs.
- Public NOAA reference and regional-inventory caches.
- The accepted, sealed Streamflow and flood-context baseline releases and their
  workflow reports, providing a fallback if a subsequent source request fails.

Output: `data/diagnostics/streamflow-production-transfer/` containing
`swc-streamflow-production.tar.gz` and its `.sha256` sidecar. Archive maps and
site-wide rendered files are excluded. Both VM checkouts share the filesystem,
so production reads this bundle directly from the staging path; no laptop cache
upload or archive retransfer is necessary.

The exporter records the staging checkout commit, snapshot dates and accepted
connected-release hash. The production checkout must match that exact commit.
Verification rejects special tar entries, unsafe paths, unexpected file types,
manifest mismatches, changed checksums and invalid baseline seals before import.
Existing differing production files are preserved in
`data/diagnostics/streamflow-production-transfer/import-backups/`. A newer
production Streamflow cutoff blocks an older seed import; do not overwrite it.

## Production helper

In `/home/crimmins/RProjects/SWClimateWatch`, with the checkout pinned to the
staging export commit:

```bash
bash -n scripts/promote-streamflow-production.sh &&
bash scripts/promote-streamflow-production.sh \
  /home/crimmins/RProjects/SWClimateWatch-staging/data/diagnostics/streamflow-production-transfer/swc-streamflow-production.tar.gz
```

The helper checks the exact production checkout/destination/state pair, takes
the production lock, runs unit/controller and transfer checks, and verifies and
imports the accepted baseline. It preserves a private backup of
`/home/crimmins/.config/swclimatewatch/production.env` under the production state
directory. It then atomically appends authoritative settings without removing
any existing configuration:

```bash
export SWC_DAILY_CONNECTED=true
export SWC_STREAMFLOW=true
export SWC_STREAMFLOW_FLOOD=true
```

These settings persist for the existing daily cron. No second cron is added.
The backup location is printed; configuration contents and credentials are not.
The helper releases its lock before calling the normal lock-owning production
readiness check and **full production daily update**. It requires newly written
Streamflow/flood reports to detect a lock-skipped run, checks both original
archive markers and validates source/rendered releases using the actual run
date, so a run crossing midnight can still be verified correctly.

Logs: `/home/crimmins/.local/state/swclimatewatch/logs/streamflow-production-*.log`.
The normal daily runner also prints its own log path. If a source or publication
step fails, inspect the reports and backup paths before retrying. After import,
`--cached` can replace the bundle path to retain current production caches and
rerun the normal daily workflow. It still verifies existing baseline seals.

## Verify and review

```bash
cat data/diagnostics/streamflow-daily/workflow-status.csv
cat data/diagnostics/streamflow-flood-daily/workflow-status.csv
Rscript scripts/check-streamflow-daily.R --run-date YYYY-MM-DD
Rscript scripts/check-streamflow-flood-daily.R --run-date YYYY-MM-DD
```

Use the actual completed production run date printed in the flood report, not
the November 28 staging date. The promotion helper performs these checks
automatically. A checker does not download data or publish files.

Review the standard production Daily Explorer: the latest-date view and its
separately dated NOAA snapshot; an earlier date with current NOAA values hidden;
both completed archive years; the one collapsed outer section and collapsed
nested tables; optional cfs reference lines and stage-only/missing-data cases.
Confirm the next scheduled daily run separately before considering promotion
monitoring complete. Keep all operational caches/releases; transfer-package
cleanup is a later, verified action.
