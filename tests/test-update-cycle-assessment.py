import importlib.util
from pathlib import Path
from contextlib import contextmanager
import shutil
import uuid
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("assessment", Path(__file__).resolve().parents[1] / "scripts/assess-update-cycle.py")
assessment = importlib.util.module_from_spec(spec)
spec.loader.exec_module(assessment)

@contextmanager
def test_directory():
    root = Path(__file__).resolve().parent
    path = root / ("assessment-fixture-" + uuid.uuid4().hex)
    path.mkdir()
    try:
        yield path
    finally:
        assert path.resolve().parent == root
        shutil.rmtree(path)

class AssessmentTests(unittest.TestCase):
    def test_complete_and_failed_runs(self):
        row, evidence = assessment.parse_log("Started: 2026-12-01T10:00:00-07:00\nStreamflow: READY; 42 gauges (10.1s).\nDaily site workflow: Published in 39m 31s.\nVM runner finished: exit=0; elapsed=2371 seconds; 2026-12-01T10:39:31-07:00")
        self.assertEqual(row["workflow_seconds"], 2371)
        self.assertEqual(row["runner_seconds"], "2371")
        self.assertEqual(row["publication"], "published")
        self.assertEqual(row["kind"], "daily")
        self.assertTrue(any("Streamflow" in line for line in evidence))
        failed, _ = assessment.parse_log("Daily site workflow: Failed in 14m 59s. Stage: monthly climate update.\nVM runner finished: exit=1; elapsed=900 seconds; end")
        self.assertEqual(failed["exit_code"], "1")
        self.assertEqual(failed["publication"], "not-confirmed")
        self.assertEqual(failed["workflow_seconds"], 899)

    def test_incomplete_and_readiness_not_success(self):
        row, _ = assessment.parse_log("Started: today\nStreamflow: READY; 42 gauges (10s).")
        self.assertEqual(row["runner_seconds"], "")
        self.assertEqual(row["status"], "in-progress-or-incomplete")
        ready, _ = assessment.parse_log("Local staging preflight: INCOMPLETE\nVM runner finished: exit=0; elapsed=6 seconds; end")
        self.assertEqual(ready["kind"], "readiness-check")
        self.assertEqual(ready["publication"], "not-confirmed")

    def test_large_logs_bounded_and_preserve_end(self):
        with test_directory() as d:
            p = Path(d) / "log"
            p.write_text("Started: beginning\n" + "x" * (9 * 1024 * 1024) + "\nVM runner finished: exit=0; elapsed=10 seconds; end\n")
            text, truncated = assessment.bounded_log(p)
            self.assertTrue(truncated)
            self.assertLess(len(text), 8 * 1024 * 1024 + 65536 + 100)
            self.assertEqual(assessment.parse_log(text)[0]["runner_seconds"], "10")

    def test_collector_excludes_duplicate_wrapper_and_writes_outside_state(self):
        with test_directory() as d:
            state = Path(d) / "state"
            logs = state / "logs"
            logs.mkdir(parents=True)
            content = "Daily site workflow: Published in 1m 0s.\nVM runner finished: exit=0; elapsed=60 seconds; end\n"
            (logs / "20261201T100000-123.log").write_text(content)
            (logs / "streamflow42-production-20261201T100000.log").write_text(content)
            before = {p.name: p.read_bytes() for p in logs.iterdir()}
            output = Path(d) / "report"
            with patch("sys.argv", ["assess", "--state", str(state), "--output", str(output), "--sample-seconds", "0"]), patch.object(assessment, "resource_sample"):
                assessment.main()
            with (output / "runs.csv").open() as f:
                self.assertEqual(len(list(assessment.csv.DictReader(f))), 1)
            self.assertEqual(before, {p.name: p.read_bytes() for p in logs.iterdir()})
            with patch("sys.argv", ["assess", "--state", str(state), "--output", str(state / "bad")]):
                with self.assertRaises(SystemExit):
                    assessment.main()
            self.assertFalse((state / "bad").exists())

if __name__ == "__main__":
    unittest.main()
