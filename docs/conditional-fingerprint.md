# Conditional pre-publication fingerprint

December 3: implemented and tested locally; staging acceptance and production
promotion have not occurred for this change.

The daily workflow previously hashed the complete source site before evaluating
whether publication was already required. The comparison is now omitted when
an explicit force, READY/PARTIAL Streamflow or Wildfire refresh, or absent/invalid
success marker already determines that publication must run. Otherwise the
existing source fingerprint comparison still controls SKIPPED_UNCHANGED.

Rendering, source/rendered publication validators, upload commands and the
post-success marker-writing path are unchanged. A live successful publication
still computes a fresh fingerprint after rendering and upload, then records it
in the success marker. A pre-render fingerprint is never reused as that marker.
Dry runs and failed publication attempts do not advance a marker. If the final
fingerprint fails after upload, the previous marker remains and the run reports
failure, preserving the previous behavior.

## Local offline checks

```r
setwd("C:/Users/Crimmins/RProjects/SWClimateWatch")
source("scripts/test-conditional-fingerprint.R")
```

This runs the targeted tests plus existing daily, map-plan, deployment, timing
and 42-gauge production safeguards under inherited staging-like feature flags.
The runner isolates operational flags, notifications and credentials inside
the test R process and restores caller settings on exit. Builders and external
publication commands are fixtures: no actual data download, map build, render,
notification or S3 upload occurs. Only temporary test markers/reports and local
test timing logs are written.

Coverage includes:

- Required publication paths call the publisher once and fingerprint once,
  afterward, including READY/PARTIAL Streamflow/Wildfire and missing markers.
- Ordinary unchanged sources still fingerprint once, skip publication and leave
  the marker byte-for-byte unchanged.
- Ordinary changed sources compare first and then fingerprint again after
  publication; the marker stores the final source state.
- A forced preview calls the preview publisher without fingerprinting or
  modifying the existing marker.
- A timed validator failure prevents the upload fixture, preserves the marker
  and records FAILED. Existing full deploy orchestration tests also confirm
  validators execute before upload commands.
- Comparison failures prevent publication; final fingerprint and upload failures
  retain the previous marker and report failure.

Expected final line:

```text
PASS: conditional fingerprints preserve publication gates and success-marker behavior.
```

The skipped scan took 96.414 seconds in the measured staging run. This is an
opportunity, not a measured saving from this implementation. A later full
staging daily run should show the skip message, no `Fingerprint source site`
timing span on required-publication paths, and a completed
`Fingerprint published source site` span. Compare representative workloads
before drawing a total-runtime conclusion. No VM or persistent schedule changes
are part of the local test.
