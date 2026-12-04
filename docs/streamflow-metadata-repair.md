# Stale primary-series metadata repair

The December 4, 2026 staging measurement retained the last verified 42-gauge
release because Santa Cruz at Tucson (USGS-09482500) failed series selection.
Cached metadata contained two primary daily-mean discharge series: one ending
in 2011 and the active series ending November 25. The seven-day recency test
rejected both for the December 3 cutoff, before any daily observation request.

When cached series selection fails in a live build, the builder refreshes that
gauge's series metadata once and repeats the same selection checks. A fresh
ambiguous response or a request failure remains a gauge failure. Offline builds
never refresh metadata. Normal valid cached selections continue to be reused.

At most two HTTP requests per run may repair series metadata, including any
pagination. They also count toward the existing global request and source-time
limits. Daily acceptance permits only these explicitly counted metadata repairs;
other metadata downloads, statistics downloads and state bootstrap remain outside
the accepted warm path. Exact roster, complete source refresh, cutoff, 60-request,
60-second and last-good-release protections remain enforced. No settings or
production files are changed by this patch.

Run locally in RStudio from the project root:

```r
source("scripts/test-streamflow-metadata-repair.R")
source("scripts/test-streamflow-metadata-repair-staging-env.R")
```

The suite uses synthetic source responses and temporary output to test stale
Tucson metadata, repaired-cache reuse, offline behavior, ambiguity, source failure,
request/rate/time bounds, network accounting and older benchmark CSV history.
It also runs the existing pilot, rolling-state, daily retention and 42-gauge
rollout tests. It makes no live requests or publication changes.

The runner temporarily isolates operational settings and credentials inside the R
process, restoring the caller's environment even if a test fails. The staging-env
regression verifies this under the expanded42 and flood-context settings. Without
that isolation, baseline synthetic retry fixtures inherit the live 42-gauge gate
and fail before the real refresh begins; this is a test-runner failure, not a
failed live metadata repair.

Before another full staging publication, pin the tested commit on staging and
run a Streamflow-only live update under its daily lock and existing staging
settings. Require all 42 gauges and a READY completed-day release before starting
the full timed staging run. No cache transfer is needed: the VM refreshes its
own stale public metadata. Production remains on its accepted release.
