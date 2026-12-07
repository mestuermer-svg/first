import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

_THIS_DIR = str(Path(__file__).resolve().parent)
if _THIS_DIR not in sys.path:
    sys.path.insert(0, _THIS_DIR)

from sim_agent_bridge import SimAgentBridge


class SimAgentBridgeHttpTests(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.bridge = SimAgentBridge(
            repo_path=Path(self._tmp.name) / "ac",
            agents_base_path=Path(self._tmp.name) / "agents",
            strikerpi_api_url="http://192.168.178.86:8080",
        )

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def test_send_agent_task_routes_via_general_sim_http_and_polls_without_ssh(self) -> None:
        calls = []

        def fake_http(path: str, payload=None, timeout: float = 12.0):
            calls.append((path, payload))
            if path == "/api/status":
                return {"policy": {"mode": "DELEGATED", "agents_paused": False, "agent_states": {"general": "active", "light": "active"}}}
            if path == "/api/general-sim/dispatch":
                return {
                    "ok": True,
                    "completed": False,
                    "state": "queued",
                    "task_id": "gs_20261204_120000_ab12",
                    "target": "general-sim",
                    "target_worker": payload.get("target_worker", ""),
                    "chain": ["General_Cyborg", "General_SIM"],
                }
            if path == "/api/general-sim/dispatch/gs_20261204_120000_ab12":
                return {
                    "ok": True,
                    "completed": True,
                    "state": "completed",
                    "task_id": "gs_20261204_120000_ab12",
                    "target": "general-sim",
                    "delegated_to": "light",
                    "sub_task_id": "gs_20261204_120000_ab12_light",
                    "chain": ["General_Cyborg", "General_SIM", "@light"],
                    "status": "VerifiedSuccess",
                    "leitstand_confirmed": True,
                    "output": "Light Status OK",
                }
            return {}

        with mock.patch.object(self.bridge, "_http_request_json", side_effect=fake_http), mock.patch("time.sleep"):
            res = self.bridge.send_agent_task(
                target_agent="light",
                prompt="status",
                wait_for_result=True,
                timeout_seconds=10,
                issued_by="General_Cyborg",
            )

        self.assertTrue(res["completed"])
        self.assertEqual(res["delegated_to"], "light")
        self.assertEqual(res["chain"], ["General_Cyborg", "General_SIM", "@light"])
        self.assertTrue(res["leitstand_confirmed"])
        self.assertEqual(res["transport"], "http_leitstand")
        dispatch_calls = [p for path, p in calls if path == "/api/general-sim/dispatch"]
        self.assertEqual(len(dispatch_calls), 1)
        self.assertEqual(dispatch_calls[0]["target_worker"], "light")
        self.assertEqual(dispatch_calls[0]["issued_by"], "General_Cyborg")

    def test_change_freeze_and_hierarchy_and_cyborg_target_blocked(self) -> None:
        with self.assertRaises(PermissionError):
            self.bridge.send_agent_task(target_agent="dark", prompt="Edit general.agent.md")

        with self.assertRaises(PermissionError):
            self.bridge.send_agent_task(target_agent="light", prompt="status", issued_by="Light")

        with self.assertRaises(PermissionError):
            self.bridge.send_agent_task(target_agent="cyborg", prompt="status")

    def test_paused_pitwall_gate_blocks_dispatch(self) -> None:
        def fake_status(path: str, payload=None, timeout: float = 12.0):
            if path == "/api/status":
                return {"policy": {"mode": "MANUAL", "agents_paused": True}}
            return {}

        with mock.patch.object(self.bridge, "_http_request_json", side_effect=fake_status):
            with self.assertRaises(PermissionError):
                self.bridge.send_agent_task(target_agent="general", prompt="status")

    def test_get_agent_status_and_protocol_use_http(self) -> None:
        def fake_http(path: str, payload=None, timeout: float = 12.0):
            if path.startswith("/api/leitstand/health"):
                return {
                    "agents": [
                        {
                            "agent_id": "general-sim",
                            "status": "ok",
                            "runtime_core": "ps_http_gateway",
                            "active_character_id": "general_sim_default",
                            "updated_at": "2026-12-04T12:00:00Z",
                        }
                    ]
                }
            if path.startswith("/api/leitstand/protocol"):
                return {"entries": [{"task_id": "gs_1", "final_status": "VerifiedSuccess"}]}
            return {}

        with mock.patch.object(self.bridge, "_http_request_json", side_effect=fake_http):
            st = self.bridge.get_agent_status("general")
            proto = self.bridge.get_leitstand_protocol(limit=5)

        self.assertTrue(st["connected"])
        self.assertEqual(st["transport"], "http")
        self.assertEqual(proto[0]["task_id"], "gs_1")

    def test_optional_ssh_direct_remains_available_for_rick_when_explicitly_requested(self) -> None:
        fake_ok = mock.Mock(returncode=0, stdout='{"task_id": "t_ssh", "status": "ok", "message": "SSH OK"}', stderr="")
        with (
            mock.patch.object(self.bridge, "get_approval_policy", return_value={"mode": "DELEGATED", "agents_paused": False}),
            mock.patch("sim_agent_bridge.subprocess.run", return_value=fake_ok) as m_sub,
        ):
            res = self.bridge.send_agent_task(
                target_agent="rick",
                prompt="status",
                wait_for_result=True,
                timeout_seconds=5,
                transport="ssh_direct",
            )

        self.assertEqual(res["status"], "ok")
        self.assertEqual(res["transport"], "ssh_direct")
        self.assertTrue(any(call.args[0][0] in {"ssh", "scp"} for call in m_sub.call_args_list))


if __name__ == "__main__":
    unittest.main()
