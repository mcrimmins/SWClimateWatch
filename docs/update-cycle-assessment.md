# Read-only update-cycle assessment

Start with existing evidence while the current VM job continues. Do not switch
branches, pull code, run a second updater, render, hash/scan the archive tree or
acquire the daily lock for this assessment. The collector never invokes those
actions and writes only a newly created directory outside both live checkouts
and scheduler state directories. Process names and counters are collected,
without process arguments, environment variables or configuration contents.

From the laptop terminal:

```bat
cd C:\Users\Crimmins\RProjects\SWClimateWatch
scp scripts/assess-update-cycle.py crimmins@10.222.142.128:/home/crimmins/incoming/assess-update-cycle.py
```

From a second VM terminal (Python 3.8+; no packages to install):

```bash
command -v python3
assessment_dir="/home/crimmins/update-cycle-assessments/$(date +%Y%m%dT%H%M%S)-$$"
nice -n 10 python3 /home/crimmins/incoming/assess-update-cycle.py --output "$assessment_dir" --max-logs 12 --sample-seconds 20
cat "$assessment_dir/README.txt"
cat "$assessment_dir/runs.csv"
cat "$assessment_dir/resources.txt"
```

The default assessment reads up to 12 native runner logs per production/staging
state directory, at most 8 MiB plus the first 64 KiB of each large log. Enclosing
promotion logs are excluded to avoid duplicate wall times. Missing log paths or
optional resource commands are reported, with no install attempted. Existing
report directories are never overwritten. The short resource sample has small,
nonzero overhead; it does not run a stress test or a benchmark.

Outputs:

- `runs.csv`: code/destination, start/end, runner and workflow elapsed seconds,
  publication result, finish status and last recognized stage.
- `timing-evidence.csv`: recognized stage markers and component summaries.
  These may repeat or overlap; they are not additive measurements.
- `resources.txt`: uptime/load, free memory, filesystem space, process names and
  lifetime CPU/RSS counters, visible scheduler lock holders, and a roughly
  20-second `vmstat` sample. The first vmstat data row is since-boot averages;
  use subsequent rows for the sample. Lock ownership is observed, never changed.
- `README.txt`: collection limitations and missing-path notes.

Repeat the same invocation with a new output directory after the run completes;
use `--sample-seconds 0` if only final log results are needed. The first report's
in-progress run is not a failure or final runtime sample. If desired, include
more history with `--max-logs 30` (up to 50 per environment).

Review daily runs separately from readiness checks and failed attempts. Compare
similar cache/source-change workloads and code versions, including any overlap
of staging/production process activity. CPU pressure, I/O wait, swapping and
concurrent jobs are leads, not proof from one short sample. Existing logs do not
provide reliable separate wall times for every copy, hash, validation, render
and S3 step. Do not assign missing time to any one of them by subtraction. Add
bounded stage timing locally and validate on staging in a later increment only
after this initial evidence identifies the missing measurements.

Keep publication/source integrity checks, automatic retries, the 14-day storm
report refresh and both archive years intact. No runtime reduction is claimed
by adding this assessment tool. The December 1 accepted run took 39m 31s; the
earlier user-reported 1h 8m run is a separate observation.

## December 3 initial VM evidence

Collected at approximately 08:33 Arizona time while the December 3 production
run continued. The R process had about 93% lifetime CPU usage (one core), and
the subsequent short vmstat intervals showed roughly 74–75% aggregate CPU idle,
zero I/O wait and no swap activity. About 11.6 GiB RAM and 145 GB filesystem
space were available. This sample supports investigating CPU work within R;
it does not establish hardware pressure or identify a specific active function.
Only one daily-run R process appeared among the displayed high-CPU processes;
that is not a complete historical concurrency assessment.

The December 1 promotion rerun and December 2 scheduled run used commit
`ccb5034ec94b0ec3e140c5d147e2589178d9e8c0`, but had different workloads:

| Recorded component | December 1 rerun | December 2 scheduled | December 3 partial capture |
| --- | --- | --- | --- |
| Full workflow | 39m 31s | 58m 58s | Not finished in this capture |
| PRISM map products | Skipped | 10m 43s | 10m 25s |
| Daily Explorer initial build | 0 rebuilt; 4.8 s | 4 rebuilt; 64.4 s | 4 rebuilt; 63.4 s |
| Station history | 0 rebuilt; 0.81 s | 62 annual chunks rebuilt; 93.791 s | 62 rebuilt; 96.106 s |
| Interactive Maps first preparation | 91.11 s | 94.971 s | Not yet captured |
| Streamflow | 10.1 s | 12.9 s | 11.7 s |
| Flood context | 6.4 s | 5.0 s | 5.2 s |

December 2 processed 24 PRISM fields and rebuilt maps; December 1 processed none
and skipped maps. The map-products stage alone represents about 55% of the
19m 27s difference between workflow totals. This is measured workload cost, not
proof that the rebuild was unnecessary or that all of that cost can be removed.
New dates and revisions must still update dependent products. Review per-family
map timings and dependency/cache reuse before selecting an optimization.

Both completed runs rendered a 213-page site and performed cached staging,
source/rendered validations and several S3 upload passes. Those stage boundaries
currently lack reliable individual wall times. Instrument them for a later
staging trial rather than assigning the remaining elapsed time by inference.
Interactive Maps' roughly 90-second first preparation even on the rerun is
another bounded investigation target, distinct from its later 2-second reuse.
Do not sum repeated summaries or nested component measurements.

The captures also show Wildfire PARTIAL with queued retries on December 2/3,
November monthly downloads pending on December 2, and one weather date awaiting
retry. Keep these freshness issues separate from performance conclusions and
check the completed December 3 result. Nothing was changed on the VM by this
local review; no optimization or saving has been demonstrated yet.
