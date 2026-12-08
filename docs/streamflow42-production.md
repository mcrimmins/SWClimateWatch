# Promote the accepted 42-gauge and Explorer sizing release

The accepted staging release includes the 42-gauge network, dated NOAA flood
context, shared timeline counts, and intrinsic Wildfire/NWS hazard frame sizing.
Production promotion uses one full daily run, with the roster/count and sizing
checks before S3 upload. No files are deleted.

1. On the laptop, run `Rscript scripts/test-streamflow42-production.R`. Commit
   only the paths in `scripts/streamflow42-production-files.txt`, push
   `codex/historic-monthly-pilot`, and record the full commit hash.
2. While holding the staging `daily.lock`, preserve tracked generated changes,
   fetch and detach staging at that exact commit, load `staging.env`, and source
   the output of `swc_streamflow_expansion_settings` from
   `scripts/streamflow-expansion-settings.sh`. Run
   `Rscript scripts/export-streamflow42-production.R`.
3. Copy both `swc-streamflow-production.tar.gz` and its `.sha256` sidecar from
   `data/diagnostics/streamflow-production-transfer/` to
   `/home/crimmins/incoming/`. This is a local copy on the VM. The existing
   archive years do not need to be transferred again. The bundle contains public
   USGS/NOAA caches, verified incremental states and accepted reference releases;
   it contains no API key or environment file.
4. While holding production's separate `daily.lock`, preserve tracked generated
   changes and detach production at the same exact commit. Release this setup
   lock before invoking the promotion wrapper, which manages its own locks.
5. Run `bash -n scripts/promote-streamflow42-production.sh`, then
   `bash scripts/promote-streamflow42-production.sh /home/crimmins/incoming/swc-streamflow-production.tar.gz`.

The wrapper requires the private USGS API key from production.env or
`/home/crimmins/.config/swclimatewatch/usgs.env`. It never prints the key.
It checks bundle contents, checksums and commit identity; seeds only the ten
added gauge states and missing public caches; and preserves existing production
baseline states, dated releases and statuses even when production is newer than
staging. Differing older expansion states are backed up before replacement.

The wrapper backs up production.env, persists the expanded42, Streamflow, flood,
connected Explorer, Wildfire, hazard and storm-report flags, and enables private
key loading on future scheduled runs. It then checks readiness, runs one full
daily update/publication, confirms new status reports, and verifies both archive
release markers and source/rendered 42-gauge data, timeline populations, frame
assets and Wildfire coverage. Logs use `streamflow42-production-*.log` in the
production state directory. A skipped or incomplete daily run cannot report
promotion success. If a run fails, inspect the log before retrying; the persistent
configuration is retained for diagnosis and the backup path is printed.

Expected final line:

```text
PASS: 42-gauge production publication, automatic updates, grey-box fixes and both archives verified.
```

Review the standard Daily Explorer and full-screen entry after publication,
including opening/closing Wildfire and NWS help on desktop and narrow screens.
Mark production completion in the roadmap only after that review succeeds.
The separately requested update-cycle efficiency review remains queued.
