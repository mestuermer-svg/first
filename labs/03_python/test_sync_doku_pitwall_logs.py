#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Unit-Tests für sync_doku_pitwall_logs.py."""

import sys
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

LAB_PY = Path(__file__).resolve().parent
if str(LAB_PY) not in sys.path:
    sys.path.insert(0, str(LAB_PY))

import sync_doku_pitwall_logs as sdp  # noqa: E402


class SyncDokuPitwallLogsTests(unittest.TestCase):
    def test_render_live_markdown_block_newest_first_and_cap_30(self) -> None:
        logs = []
        for i in range(36):
            logs.append({
                "agent": "light",
                "task_id": f"light_{i:02d}",
                "kind": "task",
                "action": "status",
                "status": "VerifiedSuccess",
                "timestamp": f"2026-12-08T10:{i:02d}:00+01:00",
                "prompt": f"Prompt {i}",
            })
            logs.append({
                "agent": "sarah",
                "task_id": f"sarah_{i:02d}",
                "kind": "task",
                "action": "coach",
                "status": "Success",
                "timestamp": f"2026-12-08T09:{i:02d}:30+00:00",
                "prompt": f"Sarah {i}",
            })

        eval_payload = {
            "generated_at": "2026-12-08T10:36:00+01:00",
            "kpis": {"total": 72, "verified_success": 36, "gaps": 0, "archived_gaps": 0, "errors": 0},
            "db_stats": {"counts": {"log_entries": 632, "tools_catalog": 59, "character_profiles": 12}},
            "coordination": {"state": {"light": {"last_task_id": "light_35"}, "rig": {"last_task_id": "rig_1"}}},
            "agent_summaries": [
                {
                    "agent": "sarah",
                    "active_logs_count": 30,
                    "tasks_count": 30,
                    "logfiles_count": 0,
                    "log_success_count": 30,
                    "log_error_count": 0,
                    "open_gaps_count": 0,
                    "success_rate_pct": 100.0,
                    "active_character_id": "pitwall_race_engineer",
                    "latest_timestamp": "2026-12-08T09:35:30+00:00",
                    "latest_status": "Success",
                },
                {
                    "agent": "light",
                    "active_logs_count": 30,
                    "tasks_count": 30,
                    "logfiles_count": 0,
                    "log_success_count": 30,
                    "log_error_count": 0,
                    "open_gaps_count": 0,
                    "success_rate_pct": 100.0,
                    "active_character_id": "qa_orchestrator",
                    "latest_timestamp": "2026-12-08T10:35:00+01:00",
                    "latest_status": "VerifiedSuccess",
                },
            ],
            "recent_logs": logs,
            "recent_protocol": [],
        }

        block = sdp.render_live_markdown_block(eval_payload, per_agent_limit=99)
        self.assertIn("max. 30 aktiv / Agent", block)
        self.assertIn("Agent <code>@sarah</code> — 30 / 30 aktive Logs (neueste oben)", block)
        self.assertIn("Agent <code>@light</code> — 30 / 30 aktive Logs (neueste oben)", block)
        stream_part = block.split("Aktuelle Gesamtliste", 1)[1]
        self.assertLess(stream_part.index("sarah_35"), stream_part.index("light_35"))
        self.assertNotIn("light_00", block)
        self.assertNotIn("sarah_05", block)

    def test_update_markdown_target_replaces_markers_preserving_rest(self) -> None:
        with TemporaryDirectory() as tmp:
            md_path = Path(tmp) / "doc.md"
            md_path.write_text(
                "# Header\n\n<!-- PITWALL-LIVE-LOGS-START -->\nALT\n<!-- PITWALL-LIVE-LOGS-END -->\n\n# Footer\n",
                encoding="utf-8",
            )
            ok = sdp.update_markdown_target(md_path, "<!-- PITWALL-LIVE-LOGS-START -->\nNEU\n<!-- PITWALL-LIVE-LOGS-END -->")
            self.assertTrue(ok)
            txt = md_path.read_text(encoding="utf-8")
            self.assertIn("# Header", txt)
            self.assertIn("# Footer", txt)
            self.assertIn("NEU", txt)
            self.assertNotIn("ALT", txt)


if __name__ == "__main__":
    unittest.main()
