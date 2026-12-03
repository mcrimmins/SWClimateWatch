#!/usr/bin/env python3
"""Read existing VM logs and resource counters; never invoke the updater."""
import argparse
import csv
import datetime as dt
import math
import re
import shutil
import subprocess
from pathlib import Path

ANSI = re.compile(r"\x1b\[[0-?]*[ -/]*[@-~]")
SUMMARY = re.compile(r"^(Timing stage |Map group |Daily site workflow:|Site-only publication |PRISM:|PRISM date:|Snow:|Stations:|Station history:|Daily Explorer:|Weather maps:|Weather coverage:|Weather means|CORe retry queue:|Wildfire:|Streamflow:|Flood context:|Monthly Climate:|NWS hazards:|Storm reports:|Interactive Maps:|Interactive Snow:|Validated maps:|Site sync complete:|VM runner finished:|Update stage )")
MARKER = re.compile(r"^(Prepare cached|Build and validate|Stage cached|Validate |Render Quarto|Upload |Sync mode:|Output created:|\[[0-9]+/[0-9]+\])")

def seconds(value):
    parts = re.fullmatch(r"\s*(?:(\d+)h\s*)?(?:(\d+)m\s*)?(?:(\d+(?:\.\d+)?)s)\.?\s*", value)
    return sum(float(x or 0) * scale for x, scale in zip(parts.groups(), (3600, 60, 1))) if parts else None

def parse_log(text, name=""):
    lines = ANSI.sub("", text).replace("\r", "\n").splitlines()
    def first(pattern):
        return next((m.group(1) for line in lines if (m := re.search(pattern, line))), "")
    total = first(r"VM runner finished: exit=\d+; elapsed=(\d+) seconds")
    end = first(r"VM runner finished: exit=\d+; elapsed=\d+ seconds; (.+)")
    exit_code = first(r"VM runner finished: exit=(\d+);")
    workflow = next((line for line in reversed(lines) if line.startswith("Daily site workflow:")), "")
    site = next((line for line in reversed(lines) if line.startswith("Site-only publication ")), "")
    measured = re.search(r"\bin ((?:\d+h\s*)?(?:\d+m\s*)?\d+(?:\.\d+)?s)", workflow or site)
    kind = "daily" if workflow or any("scripts/daily-update-and-publish.R" in line for line in lines) else "unknown"
    if not workflow and any("Local staging preflight:" in line for line in lines):
        kind = "readiness-check"
    elif not workflow and site:
        kind = "site-only"
    elif kind == "unknown" and not exit_code:
        kind = "in-progress-or-incomplete"
    stages = [line for line in lines if SUMMARY.match(line) or MARKER.match(line)]
    status = "finished" if exit_code else "in-progress-or-incomplete"
    publication = "published" if workflow.startswith("Daily site workflow: Published") or "Site-only publication complete" in site else "not-confirmed"
    return dict(log=name, kind=kind, status=status, exit_code=exit_code,
                started=first(r"^Started: (.+)"), finished=end,
                commit=first(r"^(?:Code commit|Commit|Production commit): ([a-f0-9]{40})"),
                destination=first(r"^(?:Destination|S3 destination): (.+)"),
                runner_seconds=total, workflow_seconds=seconds(measured.group(1)) if measured else "", publication=publication,
                workflow_summary=workflow or site, last_recognized_stage=stages[-1] if stages else ""), stages

def bounded_log(path):
    # Read at most 64 KiB at the start and 8 MiB at the end. AWS progress logs
    # can be large; no recursive project or data-directory scan is needed.
    with path.open("rb") as f:
        size = f.seek(0, 2)
        f.seek(0)
        if size <= 8 * 1024 * 1024:
            return f.read().decode("utf-8", errors="replace"), False
        head = f.read(65536)
        f.seek(max(65536, size - 8 * 1024 * 1024))
        tail = f.read().split(b"\n", 1)[-1]
    return (head + b"\n[Middle omitted by read-only collector]\n" + tail).decode("utf-8", errors="replace"), True

def write_csv(path, rows, fields):
    with path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)

def resource_sample(path, duration):
    commands = [["date", "--iso-8601=seconds"], ["uptime"], ["free", "-m"],
                ["df", "-h", "/home"],
                ["ps", "-eo", "pid,ppid,etimes,pcpu,pmem,rss,stat,comm", "--sort=-pcpu"],
                ["lslocks", "--output", "COMMAND,PID,TYPE,MODE,PATH"]]
    if duration:
        commands.append(["vmstat", "2", str(math.ceil(duration / 2) + 1)])
    with path.open("w", encoding="utf-8") as f:
        for command in commands:
            f.write("\n$ " + " ".join(command) + "\n")
            if not shutil.which(command[0]):
                f.write("Unavailable; no installation attempted.\n")
                continue
            try:
                result = subprocess.run(command, capture_output=True, text=True, timeout=duration + 10, check=False)
                # Process names only: never collect command arguments or environment.
                output = result.stdout.splitlines()
                if command[0] == "ps":
                    output = output[:41]
                elif command[0] == "lslocks":
                    output = output[:1] + [line for line in output[1:] if "swclimatewatch" in line.lower()]
                f.write("\n".join(output) + "\n")
                if result.returncode:
                    f.write("Command exit status: " + str(result.returncode) + "\n")
            except (OSError, subprocess.TimeoutExpired) as e:
                f.write(type(e).__name__ + "; resource sample unavailable.\n")

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--state", action="append", type=Path)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--max-logs", type=int, default=12)
    parser.add_argument("--sample-seconds", type=int, default=20)
    args = parser.parse_args()
    if not 1 <= args.max_logs <= 50 or not 0 <= args.sample_seconds <= 30:
        parser.error("max-logs must be 1..50 and sample-seconds 0..30")
    states = args.state or [Path("/home/crimmins/.local/state/swclimatewatch"), Path("/home/crimmins/.local/state/swclimatewatch-staging")]
    output = args.output.resolve()
    # Do not write inside either live checkout or state directory.
    protected = [Path("/home/crimmins/RProjects/SWClimateWatch"), Path("/home/crimmins/RProjects/SWClimateWatch-staging"), *states]
    for root in protected:
        if output == root.resolve() or root.resolve() in output.parents:
            parser.error("Choose an output directory outside project and scheduler state directories")
    output.mkdir(parents=True, exist_ok=False)
    rows, evidence, notes = [], [], []
    for state in states:
        logs = state / "logs"
        if not logs.is_dir():
            notes.append("Missing log directory: " + str(logs))
            continue
        # Native runner logs avoid double-counting enclosing promotion wrappers.
        files = sorted((p for p in logs.glob("*.log") if re.fullmatch(r"\d{8}T\d{6}-\d+\.log", p.name)), key=lambda p: p.stat().st_mtime, reverse=True)[:args.max_logs]
        for path in files:
            try:
                text, truncated = bounded_log(path)
                row, lines = parse_log(text, str(path))
                row["environment"] = state.name
                row["read_truncated"] = truncated
                row["observed_utc"] = dt.datetime.now(dt.timezone.utc).isoformat()
                rows.append(row)
                # Keep repeated component lines as observations, not additive spans.
                evidence.extend(dict(log=str(path), observation=line) for line in lines)
            except OSError as e:
                notes.append(str(path) + ": " + type(e).__name__)
    fields = ["environment", "log", "kind", "status", "exit_code", "started", "finished", "commit", "destination", "runner_seconds", "workflow_seconds", "publication", "workflow_summary", "last_recognized_stage", "read_truncated", "observed_utc"]
    write_csv(output / "runs.csv", rows, fields)
    write_csv(output / "timing-evidence.csv", evidence, ["log", "observation"])
    resource_sample(output / "resources.txt", args.sample_seconds)
    notes.extend([
        "Read-only assessment: no updater, source requests, render, upload, lock acquisition, configuration edit or deletion.",
        "Runs without a finish marker are incomplete observations, not failed or completed timing samples.",
        "Readiness checks are separate from daily runs. Promotion wrapper logs are excluded to prevent duplicate totals.",
        "Component timings overlap/repeat; do not sum them or subtract their sum from total runtime.",
        "Existing logs cannot reliably separate uninstrumented rendering, validation, hashing, copying and S3 wall times.",
        "vmstat: ignore the first row's since-boot averages; subsequent rows describe this short sample only.",
        "ps CPU percentages are lifetime averages. A single resource snapshot does not prove a bottleneck.",
        "No full directory-size scans, cache audits, checksums or credential/environment collection were performed.",
        "Repeat after the run finishes to replace incomplete evidence with final exit status and elapsed time.",
    ])
    (output / "README.txt").write_text("\n".join(notes) + "\n", encoding="utf-8")
    for row in rows:
        print(row["environment"], Path(row["log"]).name, row["kind"], row["status"], "exit=" + row["exit_code"], "seconds=" + row["runner_seconds"])
    print("Reports:", output)

if __name__ == "__main__":
    main()
