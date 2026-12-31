import copy
import sys
import unittest
from pathlib import Path
from compare_reports import compare, MATCH_FIELDS, EXPECTED

def synthetic_report():
    result = dict.fromkeys(MATCH_FIELDS, "synthetic fixture")
    result["viewport"] = [1280, 720]
    result.update(smoke_only=False, cases=[
        {"mode": mode, "instances": count, "metrics": {
            "frames": 500, "average_fps": 50.0, "p95_ms": 25.0, "p99_ms": 40.0,
            "within_16_67ms_pct": 20.0, "within_33_33ms_pct": 90.0
        }} for mode, count in sorted(EXPECTED)])
    return result

class ComparisonTest(unittest.TestCase):
    def test_change(self):
        base = synthetic_report()
        later = copy.deepcopy(base)
        for case in later["cases"]:
            case["metrics"].update(average_fps=60.0, p95_ms=20.0,
                                   within_16_67ms_pct=30.0)
        out = compare(base, later)
        self.assertEqual(len(out["cases"]), 6)
        self.assertAlmostEqual(out["cases"][0]["fps_change_pct"], 20.0)
        self.assertEqual(out["cases"][0]["p95_change_ms"], -5.0)
        self.assertEqual(out["cases"][0]["deadline_60_change_pp"], 10.0)
    def test_smoke_rejected(self):
        a = synthetic_report()
        b = copy.deepcopy(a)
        b["smoke_only"] = True
        with self.assertRaises(ValueError):
            compare(a, b)
    def test_mismatch_rejected(self):
        a = synthetic_report()
        b = copy.deepcopy(a)
        b["viewport"] = [1920, 1080]
        with self.assertRaises(ValueError):
            compare(a, b)
    def test_missing_case_rejected(self):
        a = synthetic_report()
        b = copy.deepcopy(a)
        b["cases"].pop()
        with self.assertRaises(ValueError):
            compare(a, b)
    def test_invalid_metrics_rejected(self):
        a = synthetic_report()
        b = copy.deepcopy(a)
        b["cases"][0]["metrics"]["average_fps"] = float("nan")
        with self.assertRaises(ValueError):
            compare(a, b)

if __name__ == "__main__":
    unittest.main()
