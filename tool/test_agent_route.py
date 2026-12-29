"""Exercise routing offline. Never start a provider in CI."""
import json
from pathlib import Path
import subprocess
import unittest
from unittest.mock import patch

import tv_review_route as route

MODELS = """Fetching available models...
renamed\tGemini Neon (XHigh)
later\tGemini Neon (High)
other\tOrchestrator (Neon)
rare\tClaude Opus (High)
"""


def group(name):
    return {"name": name, "buckets": [
        {"id": name + window, "window": window, "remaining_fraction": 0.8,
         "reset_time": "2027-01-01T01:00:00Z"} for window in ("5h", "weekly")
    ]}


class Routing(unittest.TestCase):
    def setUp(self):
        self.windows = {
            "primary": dict(usedPercent=82, windowDurationMins=300, resetsAt=1798765200),
            "secondary": dict(usedPercent=30, windowDurationMins=10080, resetsAt=1798765200),
        }
        self.snapshot = {"ordinaryUsageAllowed": True, "rateLimitsByLimitId": {"codex": self.windows}}
        self.groups = [group("Gemini Models"), group("Claude and GPT models")]
        self.models = MODELS
        clock = patch.object(route.time, "time", return_value=1798761600)
        self.clock = clock.start()
        self.addCleanup(clock.stop)
        mock = patch.object(route.subprocess, "run", side_effect=self.fake_cli)
        self.run_cli = mock.start()
        self.addCleanup(mock.stop)

    def fake_cli(self, args, **kwargs):
        self.assertIn(args, (["agy", "models"], ["agy", "usage", "--json"]))
        self.assertEqual(kwargs["stdin"], subprocess.DEVNULL)
        self.assertNotIn("input", kwargs)
        self.assertFalse(list(Path(kwargs["cwd"]).iterdir()))
        self.assertEqual(kwargs["timeout"], 10)
        usage = {"status": "SUCCESS", "command": {"name": "usage", "data": {"groups": self.groups}}}
        return subprocess.CompletedProcess(args, 0, self.models if args[1] == "models"
                                           else json.dumps(usage))

    def check_route(self, **kwargs):
        answer = route.advise(self.snapshot, 8, 3, 5, **kwargs)
        self.assertEqual(answer["external"], "incomplete")
        return answer

    def test_live_effort_no_packet(self):
        self.assertEqual(self.check_route(difficult=True)["candidate"], "renamed")
        self.assertEqual(self.run_cli.call_count, 2)
        self.models = MODELS.replace("Neon", "Helium")
        self.assertEqual(self.check_route(difficult=True)["candidate"], "renamed")
        self.models = MODELS.replace("XHigh", "Low")
        self.assertIsNone(self.check_route(difficult=True)["candidate"])
        self.assertEqual(self.check_route()["candidate"], "later")
        self.models = "rare\tClaude Opus (High)"
        self.assertIsNone(self.check_route()["candidate"])
        self.assertEqual(self.check_route(claude=True)["candidate"], "rare")

    def test_reordered_models_preserve_preference(self):
        rows = ["z9\tGemini Neon (XHigh)", "b2\tGemini Helium (XHigh)",
                "a1\tGemini Other (XHigh)", "d8\tGemini Neon (High)",
                "c7\tGemini Helium (High)", "a0\tGemini Other (High)",
                "aa\tClaude Sonnet (High)", "zz\tClaude Opus (High)"]
        for listing in (rows, reversed(rows)):
            self.models = "\n".join(listing)
            self.assertEqual(self.check_route(difficult=True)["candidate"], "b2")
            self.assertEqual(self.check_route()["candidate"], "c7")
            self.assertEqual(self.check_route(difficult=True, claude=True)["candidate"], "zz")

    def test_reset_optional_only_for_full_buckets(self):
        for bucket in self.groups[0]["buckets"]:
            with patch.dict(bucket, remaining_fraction=1):
                del bucket["reset_time"]
                self.assertEqual(self.check_route()["candidate"], "later")
                for value in (True, 0.999999, "1", None):
                    with patch.dict(bucket, remaining_fraction=value):
                        self.assertIsNone(self.check_route()["candidate"])
                for reset in (None, "", "2027-01-01T00:00:00Z", "2027-01-01T01:00:00"):
                    with patch.dict(bucket, reset_time=reset):
                        self.assertIsNone(self.check_route()["candidate"])

    def test_clock_skew_only_at_far_end_of_window(self):
        bucket = self.groups[0]["buckets"][0]
        for reset in ("2027-01-01T00:00:00Z", "2027-01-01T05:00:06Z"):
            bucket["reset_time"] = reset
            self.assertIsNone(self.check_route()["candidate"])
        bucket["reset_time"] = "2027-01-01T05:00:05Z"
        self.assertEqual(self.check_route()["candidate"], "later")
        now = self.clock.return_value
        for reset in (now, now + 18006):
            self.windows["primary"]["resetsAt"] = reset
            self.assertEqual(self.check_route()["native"], "hold")
        self.windows["primary"]["resetsAt"] = now + 18005
        self.assertIn("fresh", self.check_route()["native"])

    def test_routine_review_requires_recognized_effort(self):
        for family in ("Gemini", "Claude"):
            for suffix in ("", " (Low)", " (Unknown)"):
                with self.subTest(family=family, suffix=suffix):
                    self.models = f"renamed\t{family} Model{suffix}"
                    result = self.check_route(claude=family == "Claude")
                    self.assertIsNone(result["candidate"])
                    self.assertIn("fresh", result["native"])
        self.models = "only\tGemini Model (XHigh)"
        self.assertEqual(self.check_route()["candidate"], "only")

    def test_missing_usage_permission_holds_before_discovery(self):
        del self.snapshot["ordinaryUsageAllowed"]
        self.assertEqual(self.check_route(), dict(native="hold", external="incomplete",
                                                  candidate=None))
        self.run_cli.assert_not_called()

    def test_group_and_window(self):
        for window in (0, 1):
            quota = self.groups[0]["buckets"][window]
            for remaining in (0, 0.08, -1, 2, True, None, "unknown"):
                quota["remaining_fraction"] = remaining
                self.assertIsNone(self.check_route()["candidate"])
                self.assertEqual(self.check_route(claude=True)["candidate"], "rare")
            quota["remaining_fraction"] = 0.8
        quota["reset_time"] = "2026-12-30T00:00:00Z"
        self.assertIsNone(self.check_route()["candidate"])
        self.groups[0]["buckets"].pop()
        self.assertIsNone(self.check_route()["candidate"])

    def test_stop_before_discovery(self):
        for key, value in (("primary", 90), ("secondary", 95), ("secondary", 93),
                           ("primary", True), ("secondary", -1), ("primary", None)):
            with patch.dict(self.windows[key], usedPercent=value):
                self.assertEqual(self.check_route()["native"], "hold")
        self.windows["primary"]["resetsAt"] = 1
        self.assertEqual(self.check_route()["native"], "hold")
        self.run_cli.assert_not_called()

    def test_account_denial(self):
        for patch_data in (dict(ordinaryUsageAllowed=False),
                           dict(rateLimits=dict(rateLimitReachedType="blocked"))):
            with patch.dict(self.snapshot, **patch_data):
                self.assertEqual(self.check_route()["native"], "hold")
        self.windows["credits"] = dict(spendControlReached=True)
        self.assertEqual(self.check_route()["native"], "hold")
        self.run_cli.assert_not_called()

    def test_verification_reserve_and_reset(self):
        self.snapshot = {"ordinaryUsageAllowed": True, "rateLimits": self.windows}
        self.windows["secondary"]["usedPercent"] = 88
        self.assertEqual(self.check_route(), dict(native="hold", external="incomplete",
                                                  candidate="later"))
        self.clock.side_effect = [1798761600, 1798761601, 1798765201]
        self.assertIsNone(self.check_route()["candidate"])

    def test_unavailable_provider_and_cancellation(self):
        for error in (FileNotFoundError(), subprocess.TimeoutExpired("agy", 10),
                      subprocess.CalledProcessError(1, "agy")):
            self.run_cli.side_effect = error
            result = self.check_route()
            self.assertIsNone(result["candidate"])
            self.assertIn("fresh", result["native"])
        self.run_cli.side_effect = KeyboardInterrupt
        with self.assertRaises(KeyboardInterrupt):
            self.check_route()

    def test_reject_incomplete_or_unbound_results(self):
        ids = dict(base="a"*40, ancestor="b"*40, head="c"*40)
        clean = dict(status="complete", revisions=ids, findings=[], risks="untested UI")
        finding = dict(severity="high", file="app.dart", line=2, trigger="exit",
                       expected="close", observed="hang", evidence="loop", test="exit once")
        self.assertTrue(route.valid_report(json.dumps(clean), ids))
        self.assertTrue(route.valid_report(json.dumps(dict(clean, findings=[finding])), ids))
        for update in (dict(status="refused"), dict(status="cancelled"), dict(tools=["read"]),
                       dict(findings=[{}]), dict(revisions=dict(ids, head="d"*40)),
                       dict(risks="x"*8200)):
            self.assertFalse(route.valid_report(json.dumps(dict(clean, **update)), ids))
        for raw in ("", "refused", "{", "null", '{"status":"refused","status":"complete"}'):
            self.assertFalse(route.valid_report(raw, ids))
