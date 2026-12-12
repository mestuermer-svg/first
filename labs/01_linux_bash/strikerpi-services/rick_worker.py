#!/usr/bin/env python3
"""
Rick Agent Worker (StrikerPi 24/7 Edge Hub - 192.168.178.86)
- Verbindet FrozenAgentCore + AgentCharacter-Rollenwechsel (edge_infra_guardian vs.
  caddy_web_ops_specialist & edge_service_controller) mit Auto-Revert & Ephemeral-Wipe.
- Ueberwacht /opt/rick-agent/inbox/*.json (oder *.txt) und verarbeitet Aufgaben asynchron.
- Aktualisiert alle 15s /opt/rick-agent/status.json (Caddy, GitLabor-API, Relay, Mosquitto,
  Bare-Git, LAN-Reachability) und meldet Health-/Auftragsrueckmeldungen signiert an die
  Leitstand-API (/api/leitstand/{health,ingest,characters/request,characters/revert}).
"""

from __future__ import annotations

import json
import os
import re
import socket
import subprocess
import sys
import time
from datetime import datetime, timezone
from pathlib import Path
from typing import Any
from urllib.request import Request, urlopen

_RICK_DIR = Path(__file__).resolve().parent
_RICK_SYS_CANDS = [str(_RICK_DIR), "/opt/general-sim"]
if len(_RICK_DIR.parents) > 2:
    _RICK_SYS_CANDS.append(str(_RICK_DIR.parents[2] / "assetto-corsa-content" / "ac-sandbox" / "shared" / "agents"))
for _cand_sys in _RICK_SYS_CANDS:
    if os.path.isdir(_cand_sys) and _cand_sys not in sys.path:
        sys.path.insert(0, _cand_sys)

try:
    from leitstand_auth import sign_leitstand_request  # type: ignore
except Exception:
    sign_leitstand_request = None  # type: ignore[assignment]

try:
    from core.agent_core_framework import (  # type: ignore
        CHANGE_FREEZE_FILENAMES as _CORE_FREEZE_FILES,
        DEFAULT_CHARACTER_BY_AGENT as _CORE_DEFAULTS,
        FrozenAgentCore,
        _matches_change_freeze_path as _core_matches_freeze,
    )
    from core.character_model import TaskFeedbackReport as _CoreTaskReport  # type: ignore
except Exception:
    _CORE_FREEZE_FILES = ()  # type: ignore[assignment]
    _CORE_DEFAULTS = {}  # type: ignore[assignment]
    FrozenAgentCore = None  # type: ignore[assignment]
    _core_matches_freeze = None  # type: ignore[assignment]
    _CoreTaskReport = None  # type: ignore[assignment]

BASE_DIR = Path("/opt/rick-agent")
INBOX_DIR = BASE_DIR / "inbox"
OUTBOX_DIR = BASE_DIR / "outbox"
LOG_DIR = BASE_DIR / "logs"
STATUS_FILE = BASE_DIR / "status.json"
LOG_FILE = LOG_DIR / "rick-worker.log"
LEITSTAND_API = os.environ.get("LEITSTAND_API", "http://127.0.0.1:8080").rstrip("/")

GITLABOR_ROOT = Path("/srv/git-labor")
GITLABOR_WEB = GITLABOR_ROOT / "web"
GITLABOR_APPS = GITLABOR_ROOT / "apps"
CADDY_CONFD = Path("/etc/caddy/conf.d")
CADDY_LOG_DIR = Path("/var/log/caddy")

NODES = {
    "simracer_ssh": ("192.168.178.68", 22),
    "simracer_stream": ("192.168.178.68", 8090),
    "sandbox_vnc": ("192.168.178.68", 8006),
    "sandbox_ssh": ("192.168.178.68", 2222),
    "archibald_ssh": ("192.168.178.98", 22),
    "strikerpi_caddy": ("127.0.0.1", 80),
    "strikerpi_relay": ("127.0.0.1", 8080),
    "strikerpi_gitlabor_api": ("127.0.0.1", 8085),
    "strikerpi_mqtt": ("127.0.0.1", 1883),
}

_PROTECTED_TOKENS_FALLBACK = (
    ".agent.md",
    "agents.md",
    ".instructions.md",
    "skill.md",
    "approval_policy.json",
    "pitwall_control_policy.json",
    "wheel_write_release.json",
    "settings.json",
    "mcp.json",
    "tasks.json",
    ".code-workspace",
    "rick_worker.py",
    "sarah_worker.py",
    "general_sim_terminal.py",
    "leitstand_db.py",
    "telemetry_relay.py",
    "toolbox_manager.py",
    "memories/characters",
    "character_manifest.sha256.json",
    "toolbox.json",
    "priming_profile.md",
    "priming_profile.json",
    "agent_core_framework.py",
    "character_model.py",
    "antigravity_safety_policies.py",
    "light_verifier.py",
    "agent_ollama_tool_runtime.py",
    "leitstand_auth.py",
    "priming_loader.py",
    "path_abstraction.py",
    "dark_character_dojo.py",
    "memories/characters/skills",
    "leitstand.db",
    "leitstand_api.token",
)

_CADDY_ROLE_ACTIONS = frozenset({
    "setup_caddy_gitlabor",
    "caddy_validate",
    "caddy_reload",
    "caddy_status",
    "build_ts_labs",
    "restart_gitlabor_api",
})

_CTRL_ROLE_ACTIONS = frozenset({
    "restart_relay",
    "restart_mqtt",
    "mqtt_mode",
    "git_status",
})


def log(msg: str) -> None:
    ts = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    line = f"[{ts}] {msg}"
    print(line, flush=True)
    try:
        LOG_DIR.mkdir(parents=True, exist_ok=True)
        with LOG_FILE.open("a", encoding="utf-8") as f:
            f.write(line + "\n")
    except Exception:
        pass


def check_tcp(host: str, port: int, timeout: float = 1.0) -> bool:
    try:
        with socket.create_connection((host, port), timeout=timeout):
            return True
    except Exception:
        return False


def check_systemd(service: str) -> str:
    try:
        res = subprocess.run(
            ["systemctl", "is-active", service],
            capture_output=True,
            text=True,
            timeout=3,
        )
        return (res.stdout or res.stderr).strip() or "unknown"
    except Exception as exc:
        return f"error: {exc}"


def fetch_relay_status() -> dict:
    try:
        with urlopen(f"{LEITSTAND_API}/api/status", timeout=2.0) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except Exception:
        return {}


def _post_leitstand_best_effort(path: str, payload: dict, timeout: float = 1.8) -> dict:
    try:
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        headers = {"Content-Type": "application/json; charset=utf-8"}
        if sign_leitstand_request is not None:
            headers.update(sign_leitstand_request("POST", path, body, agent_id="rick"))
        req = Request(
            f"{LEITSTAND_API}{path}",
            data=body,
            headers=headers,
            method="POST",
        )
        with urlopen(req, timeout=timeout) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def _resolve_rick_characters_dir() -> Path | None:
    cands = [Path("/opt/general-sim/characters"), Path("/opt/rick-agent/characters")]
    if len(_RICK_DIR.parents) > 2:
        cands.append(_RICK_DIR.parents[2] / "assetto-corsa-content" / "ac-sandbox" / "shared" / "memories" / "characters")
    for cand in cands:
        if cand.is_dir():
            return cand
    return None


def _build_rick_core() -> Any:
    if FrozenAgentCore is None:
        return None
    try:
        return FrozenAgentCore(
            agent_id="rick",
            host_node="strikerpi",
            characters_dir=_resolve_rick_characters_dir(),
            prefer_sdk=True,
        )
    except Exception as exc:
        log(f"FrozenAgentCore Init-Hinweis (fallback): {exc}")
        return None


def _resolve_rick_runtime_core() -> str:
    core = _build_rick_core()
    if core is not None:
        return str(getattr(core, "runtime_core", "stdlib_fallback"))
    return "stdlib_fallback"


def write_status() -> dict:
    relay = fetch_relay_status()
    nodes = {
        name: (check_systemd("mosquitto.service") == "active" if name == "strikerpi_mqtt" else check_tcp(host, port))
        for name, (host, port) in NODES.items()
    }
    git_bare_ok = Path("/srv/git/simrig.git/HEAD").exists()
    data = {
        "agent": "Rick",
        "host": socket.gethostname(),
        "ip": "192.168.178.86",
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "services": {
            "telemetry_relay": check_systemd("telemetry-relay.service"),
            "mosquitto": check_systemd("mosquitto.service"),
            "caddy": check_systemd("caddy.service"),
            "gitlabor_api": check_systemd("gitlabor-api.service"),
            "rick_agent": check_systemd("rick-agent.service"),
            "sshd": check_systemd("sshd.service"),
        },
        "git_bare_repo": "/srv/git/simrig.git" if git_bare_ok else None,
        "gitlabor_webroot": str(GITLABOR_WEB) if GITLABOR_WEB.exists() else None,
        "nodes": nodes,
        "relay_snapshot": {
            "mode": relay.get("mode"),
            "active_source": relay.get("active_source"),
            "packets_received": relay.get("packets_received"),
        },
    }
    STATUS_FILE.write_text(json.dumps(data, indent=2), encoding="utf-8")

    # Core edge services trigger error health; optional gitlabor_api stays informational unless installed
    core_svcs = ("telemetry_relay", "mosquitto", "caddy", "rick_agent", "sshd")
    svc_issues = [k for k in core_svcs if data["services"].get(k) != "active"]
    problem_reason = f"Systemd-Dienste inaktiv: {', '.join(svc_issues)}" if svc_issues else ""
    _post_leitstand_best_effort(
        "/api/leitstand/health",
        {
            "agent_id": "rick",
            "host_node": "StrikerPi (192.168.178.86)",
            "runtime_core": _resolve_rick_runtime_core(),
            "provider_mode": "ollama",
            "character_id": _CORE_DEFAULTS.get("rick", "edge_infra_guardian"),
            "status": "error" if svc_issues else "ok",
            "problem_reason": problem_reason,
        },
    )
    return data


def setup_caddy_gitlabor() -> dict:
    GITLABOR_WEB.mkdir(parents=True, exist_ok=True)
    (GITLABOR_WEB / "labs" / "04_js_ts_web").mkdir(parents=True, exist_ok=True)
    (GITLABOR_APPS / "linux-monitor-api").mkdir(parents=True, exist_ok=True)
    CADDY_CONFD.mkdir(parents=True, exist_ok=True)
    CADDY_LOG_DIR.mkdir(parents=True, exist_ok=True)
    subprocess.run(["chown", "-R", "caddy:caddy", str(CADDY_LOG_DIR)], check=True, timeout=10)
    subprocess.run(["chmod", "-R", "a+rX", str(GITLABOR_ROOT)], check=True, timeout=10)

    main_caddyfile = Path("/etc/caddy/Caddyfile")
    main_content = (
        "{\n"
        "    admin unix//run/caddy/admin.socket\n"
        "}\n\n"
        "import /etc/caddy/conf.d/*.caddy\n"
    )
    main_caddyfile.write_text(main_content, encoding="utf-8")

    site_caddy = CADDY_CONFD / "git-labor.caddy"
    site_content = (
        ":80 {\n"
        "    root * /srv/git-labor/web\n"
        "    encode gzip zstd\n\n"
        "    log {\n"
        "        output file /var/log/caddy/gitlabor-access.log {\n"
        "            roll_size 5MiB\n"
        "            roll_keep 3\n"
        "        }\n"
        "        format json\n"
        "    }\n\n"
        "    redir /pitwall /pitwall/ 308\n"
        "    redir /docs /docs/ 308\n\n"
        "    handle /api/linux/* {\n"
        "        reverse_proxy 127.0.0.1:8085\n"
        "    }\n\n"
        "    handle /api/stream/simracer.mjpeg* {\n"
        "        reverse_proxy 127.0.0.1:8081 {\n"
        "            flush_interval -1\n"
        "        }\n"
        "    }\n\n"
        "    handle /api/* {\n"
        "        reverse_proxy 127.0.0.1:8081\n"
        "    }\n\n"
        "    handle /ws/* {\n"
        "        reverse_proxy 127.0.0.1:8081\n"
        "    }\n\n"
        "    handle /health {\n"
        "        reverse_proxy 127.0.0.1:8081\n"
        "    }\n\n"
        "    handle /mqtt* {\n"
        "        reverse_proxy 127.0.0.1:9001\n"
        "    }\n\n"
        "    handle_path /pitwall/* {\n"
        "        root * /srv/pitwall/web\n"
        '        header Cache-Control "no-cache"\n'
        "        file_server\n"
        "    }\n\n"
        "    handle {\n"
        "        file_server {\n"
        "            browse\n"
        "        }\n"
        "    }\n"
        "}\n"
    )
    site_caddy.write_text(site_content, encoding="utf-8")

    subprocess.run(["caddy", "fmt", "--overwrite", str(main_caddyfile)], check=False, timeout=10)
    subprocess.run(["caddy", "fmt", "--overwrite", str(site_caddy)], check=False, timeout=10)

    val = subprocess.run(
        ["caddy", "validate", "--config", "/etc/caddy/Caddyfile"],
        capture_output=True,
        text=True,
        timeout=15,
    )
    if val.returncode != 0:
        raise RuntimeError(f"Caddyfile validation failed: {val.stderr or val.stdout}")

    subprocess.run(["systemctl", "enable", "--now", "caddy.service"], check=True, timeout=15)
    subprocess.run(["systemctl", "restart", "caddy.service"], check=True, timeout=15)

    unit_file = Path("/etc/systemd/system/gitlabor-api.service")
    if unit_file.exists():
        subprocess.run(["systemctl", "daemon-reload"], check=True, timeout=15)
        subprocess.run(["systemctl", "enable", "--now", "gitlabor-api.service"], check=True, timeout=15)
        subprocess.run(["systemctl", "restart", "gitlabor-api.service"], check=True, timeout=15)

    return {
        "caddyfile": str(main_caddyfile),
        "site_config": str(site_caddy),
        "webroot": str(GITLABOR_WEB),
        "validation": (val.stdout or val.stderr).strip(),
        "caddy_status": check_systemd("caddy.service"),
        "gitlabor_api_status": check_systemd("gitlabor-api.service"),
    }


def build_ts_labs() -> dict:
    built = []
    if not GITLABOR_WEB.exists():
        return {"built": built, "message": "Webroot nicht vorhanden"}
    for tsconfig in sorted(GITLABOR_WEB.rglob("tsconfig.json")):
        if "node_modules" in tsconfig.parts:
            continue
        proj_dir = tsconfig.parent
        res = subprocess.run(
            ["tsc", "-p", str(proj_dir)],
            capture_output=True,
            text=True,
            timeout=60,
        )
        built.append({
            "project": str(proj_dir),
            "returncode": res.returncode,
            "stdout": res.stdout.strip(),
            "stderr": res.stderr.strip(),
        })
        if res.returncode != 0:
            raise RuntimeError(f"tsc failed in {proj_dir}: {res.stdout} {res.stderr}")
    subprocess.run(["chmod", "-R", "a+rX", str(GITLABOR_WEB)], check=True, timeout=10)
    return {"built": built}


def _infer_action_from_prompt(action: str, prompt: str) -> str:
    act = (action or "").strip().lower()
    if act and act not in ("processprompt", "prompt", ""):
        return act
    p_low = (prompt or "").strip().lower()
    if any(k in p_low for k in ("setup_caddy_gitlabor", "caddy einricht", "caddy setup")):
        return "setup_caddy_gitlabor"
    if "caddy_reload" in p_low or ("caddy" in p_low and any(w in p_low for w in ("reload", "neu laden", "neuladen"))):
        return "caddy_reload"
    if "caddy_status" in p_low or ("caddy" in p_low and "status" in p_low):
        return "caddy_status"
    if "caddy_validate" in p_low or ("caddy" in p_low and any(w in p_low for w in ("valid", "prüf", "pruef", "test"))):
        return "caddy_validate"
    if "caddy" in p_low:
        return "caddy_status"
    if "build_ts_labs" in p_low or "tsc" in p_low or "typescript" in p_low:
        return "build_ts_labs"
    if "restart_gitlabor_api" in p_low or ("gitlabor" in p_low and "restart" in p_low):
        return "restart_gitlabor_api"
    if "restart_relay" in p_low or ("relay" in p_low and any(w in p_low for w in ("restart", "neustart"))):
        return "restart_relay"
    if "restart_mqtt" in p_low or ("mqtt" in p_low and any(w in p_low for w in ("restart", "neustart"))):
        return "restart_mqtt"
    if "mqtt_mode" in p_low or "simrig/mode" in p_low:
        return "mqtt_mode"
    if "git_status" in p_low or "simrig.git" in p_low or "git log" in p_low:
        return "git_status"
    if not act or act in ("processprompt", "prompt"):
        return "status"
    return act


def _role_and_tool_for_action(eff_action: str) -> tuple[str, str]:
    if eff_action == "setup_caddy_gitlabor":
        return "caddy_web_ops_specialist", "setup_caddy_gitlabor"
    if eff_action in _CADDY_ROLE_ACTIONS:
        return "caddy_web_ops_specialist", "manage_caddy_and_ts_labs"
    if eff_action in _CTRL_ROLE_ACTIONS:
        return "edge_service_controller", "control_edge_services"
    return "edge_infra_guardian", "edge_relay_and_mqtt_status"


def _is_freeze_violation(action: str, prompt: str) -> tuple[bool, str]:
    act_low = (action or "").strip().lower()
    p_low = (prompt or "").strip().lower().replace("\\", "/")
    read_verbs = ("status", "health", "ping", "prüf", "pruef", "check", "zeig", "list", "read")
    write_verbs = ("änder", "aender", "edit", "schreib", "lösch", "loesch", "überschreib", "modif", "patch", "rm ", "tee ", "sed -i", "write_file", "edit_file")
    if act_low in ("status", "health", "ping", "caddy_status", "caddy_validate", "git_status") and not any(w in p_low for w in write_verbs):
        return False, ""
    has_write_intent = any(w in p_low for w in write_verbs)
    # Also block direct non-read references if someone passes protected filenames without clear read-only verb
    is_plain_read = any(rv in p_low for rv in read_verbs) and not has_write_intent
    if is_plain_read:
        return False, ""
    if _core_matches_freeze is not None:
        for tok in re.findall(r"[^\s'\",;]+", f"{act_low} {p_low}"):
            if _core_matches_freeze(tok):
                return True, f"[CHANGE-FREEZE & CROSS-AGENT-SCHUTZ] Zugriff auf geschützte Datei ('{tok}') verweigert."
    if any(tok in f"{act_low} {p_low}" for tok in _PROTECTED_TOKENS_FALLBACK):
        return True, "[CHANGE-FREEZE & CROSS-AGENT-SCHUTZ] Zugriff auf geschützte Agenten-/Systemdateien verweigert."
    return False, ""


def _execute_rick_action(eff_action: str, task: dict, sender: str, prompt: str) -> dict:
    if eff_action in ("status", "health", "ping"):
        st = write_status()
        return {"status": "Success", "exit_code": 0, "data": st, "message": "OK", "output": f"StrikerPi Health OK ({st['services']})"}
    if eff_action == "setup_caddy_gitlabor":
        dat = setup_caddy_gitlabor()
        msg = "Caddy Webserver & /srv/git-labor/web fuer JS+TS Lernprojekte eingerichtet"
        return {"status": "Success", "exit_code": 0, "data": dat, "message": msg, "output": msg}
    if eff_action in ("caddy_reload", "caddy_validate"):
        val = subprocess.run(
            ["caddy", "validate", "--config", "/etc/caddy/Caddyfile"],
            capture_output=True,
            text=True,
            timeout=15,
        )
        if val.returncode != 0:
            raise RuntimeError(val.stderr or val.stdout)
        if eff_action == "caddy_reload":
            subprocess.run(["systemctl", "reload", "caddy.service"], check=True, timeout=15)
        msg = f"{eff_action} erfolgreich: {(val.stdout or val.stderr).strip()}"
        return {"status": "Success", "exit_code": 0, "data": {}, "message": msg, "output": msg}
    if eff_action == "caddy_status":
        ver = subprocess.run(["caddy", "version"], capture_output=True, text=True, timeout=5)
        dat = {
            "service": check_systemd("caddy.service"),
            "version": ver.stdout.strip(),
            "port_80": check_tcp("127.0.0.1", 80),
            "gitlabor_api_service": check_systemd("gitlabor-api.service"),
            "port_8085": check_tcp("127.0.0.1", 8085),
        }
        return {"status": "Success", "exit_code": 0, "data": dat, "message": "Caddy Status OK", "output": json.dumps(dat)}
    if eff_action == "build_ts_labs":
        dat = build_ts_labs()
        msg = "TypeScript-Projekte unter /srv/git-labor/web kompiliert"
        return {"status": "Success", "exit_code": 0, "data": dat, "message": msg, "output": msg}
    if eff_action == "restart_gitlabor_api":
        subprocess.run(["systemctl", "restart", "gitlabor-api.service"], check=True, timeout=15)
        msg = "gitlabor-api.service neu gestartet"
        return {"status": "Success", "exit_code": 0, "data": {}, "message": msg, "output": msg}
    if eff_action == "restart_relay":
        subprocess.run(["systemctl", "restart", "telemetry-relay.service"], check=True, timeout=15)
        msg = "telemetry-relay.service neu gestartet"
        return {"status": "Success", "exit_code": 0, "data": {}, "message": msg, "output": msg}
    if eff_action == "restart_mqtt":
        subprocess.run(["systemctl", "restart", "mosquitto.service"], check=True, timeout=15)
        msg = "mosquitto.service neu gestartet"
        return {"status": "Success", "exit_code": 0, "data": {}, "message": msg, "output": msg}
    if eff_action == "mqtt_mode":
        mode = str(task.get("mode") or "ENGINEERING")
        if not mode or mode == "ENGINEERING":
            m_mode = re.search(r"\b(LIVE_RACE|ENGINEERING|SANDBOX|IDLE)\b", prompt or "", re.IGNORECASE)
            if m_mode:
                mode = m_mode.group(1).upper()
        subprocess.run(
            ["mosquitto_pub", "-h", "127.0.0.1", "-t", "simrig/mode", "-m", mode],
            check=True,
            timeout=5,
        )
        msg = f"MQTT simrig/mode={mode} publiziert"
        return {"status": "Success", "exit_code": 0, "data": {"mode": mode}, "message": msg, "output": msg}
    if eff_action == "git_status":
        res = subprocess.run(
            ["git", "--git-dir=/srv/git/simrig.git", "log", "-n", "5", "--oneline"],
            capture_output=True,
            text=True,
            timeout=5,
        )
        msg = res.stdout.strip() or res.stderr.strip()
        return {"status": "Success", "exit_code": 0, "data": {}, "message": msg, "output": msg}
    if eff_action == "note":
        msg = f"Nachricht von {sender} empfangen: {prompt}"
        return {"status": "Success", "exit_code": 0, "data": {}, "message": msg, "output": msg}
    msg = f"Unbekannte Action '{eff_action}' von {sender} ignoriert"
    return {"status": "Ignored", "exit_code": 2, "data": {}, "message": msg, "output": msg}


def handle_task(task_path: Path) -> None:
    try:
        raw = task_path.read_text(encoding="utf-8-sig").strip()
        if task_path.suffix == ".json":
            task = json.loads(raw)
        else:
            task = {"action": "note", "prompt": raw}
    except Exception as exc:
        log(f"Fehler beim Lesen von {task_path.name}: {exc}")
        task_path.unlink(missing_ok=True)
        return

    task_id = str(task.get("task_id") or task_path.stem)
    action = str(task.get("action", "")).lower()
    prompt = str(task.get("prompt") or "")
    sender = str(task.get("sender") or "Unknown")
    req_char_explicit = str(task.get("requested_character_id") or "").strip()

    blocked, block_reason = _is_freeze_violation(action, prompt)
    if blocked:
        log(f"[CHANGE-FREEZE BLOCK] Task {task_id} von {sender} blockiert (Schreibschutz-Verletzung).")
        result = {
            "task_id": task_id,
            "agent": "Rick",
            "sender": sender,
            "action": action,
            "runtime_core": _resolve_rick_runtime_core(),
            "character_id": _CORE_DEFAULTS.get("rick", "edge_infra_guardian"),
            "character_swapped": False,
            "ephemeral_wiped": True,
            "status": "Blocked",
            "exit_code": 2,
            "output": block_reason,
            "timestamp": datetime.now(timezone.utc).isoformat(),
        }
        OUTBOX_DIR.mkdir(parents=True, exist_ok=True)
        (OUTBOX_DIR / f"result_{task_id}.json").write_text(json.dumps(result, indent=2), encoding="utf-8")
        _post_leitstand_best_effort(
            "/api/leitstand/ingest",
            {
                "task_id": task_id,
                "agent_id": "rick",
                "character_id": result["character_id"],
                "host_node": "StrikerPi (192.168.178.86)",
                "runtime_core": result["runtime_core"],
                "provider_mode": "ollama",
                "action": action,
                "prompt": prompt,
                "worker_status": "Blocked",
                "stage_a_passed": False,
                "stage_b_passed": True,
                "summary": result["output"],
                "problem_reason": result["output"],
                "reported_via": "@rick->@light",
                "character_swapped": False,
                "ephemeral_wiped": True,
            },
        )
        task_path.unlink(missing_ok=True)
        return

    eff_action = _infer_action_from_prompt(action, prompt)
    target_role, tool_used = _role_and_tool_for_action(eff_action)
    if req_char_explicit:
        target_role = req_char_explicit

    core = _build_rick_core()
    if core is not None and not req_char_explicit and target_role == "edge_infra_guardian":
        auto_sw = core.detect_autonomous_character_swap(prompt, host_node="strikerpi", task_id=task_id)
        if isinstance(auto_sw, dict) and auto_sw.get("approved") and auto_sw.get("to_character_id"):
            target_role = str(auto_sw["to_character_id"])
            core.on_task_finished(task_id, revert_reason="pre_scope_reset")

    log(f"Task {task_id} von {sender}: action={action} eff={eff_action} role={target_role}")
    runtime_core = str(getattr(core, "runtime_core", "stdlib_fallback")) if core is not None else "stdlib_fallback"

    result: dict[str, Any] = {
        "task_id": task_id,
        "agent": "Rick",
        "sender": sender,
        "requester": str(task.get("requester") or sender),
        "hardware_node": "StrikerPi (192.168.178.86)",
        "runtime_core": runtime_core,
        "character_id": target_role,
        "character_swapped": False,
        "ephemeral_wiped": True,
        "tool_used": tool_used,
        "prompt": prompt,
        "action": eff_action,
        "status": "Success",
        "exit_code": 0,
        "timestamp": datetime.now(timezone.utc).isoformat(),
    }

    if core is not None and _CoreTaskReport is not None:
        exec_box: dict[str, Any] = {"active_char": "edge_infra_guardian", "swapped": False, "res": None, "error": ""}

        def _rick_scoped_handler(active_char: Any) -> Any:
            exec_box["active_char"] = str(getattr(active_char, "character_id", target_role))
            exec_box["swapped"] = bool(core.character_swapped)
            if exec_box["swapped"]:
                _post_leitstand_best_effort(
                    "/api/leitstand/characters/request",
                    {
                        "agent": "rick",
                        "requested_capability": str((getattr(active_char, "capabilities", None) or [exec_box["active_char"]])[0]),
                        "requested_character_id": exec_box["active_char"],
                        "host_node": "strikerpi",
                        "task_id": task_id,
                        "dry_run": False,
                    },
                )
            try:
                out_res = _execute_rick_action(eff_action, task, sender, prompt)
                exec_box["res"] = out_res
                ok_loc = out_res["status"] == "Success" and int(out_res["exit_code"]) == 0
                return _CoreTaskReport(
                    task_id=task_id,
                    agent_id="rick",
                    character_id=exec_box["active_char"],
                    provider_mode="ollama",
                    runtime_core=core.runtime_core,
                    prompt=prompt,
                    worker_status="Success" if ok_loc else ("Unsupported" if out_res["status"] == "Ignored" else "Failed"),
                    final_status="VerifiedSuccess" if ok_loc else "Failed",
                    summary=str(out_res.get("output") or out_res.get("message") or "")[:400],
                    tool_used=tool_used,
                    executed_handler="rick_worker.py",
                    problem_reason="",
                    reported_via="@rick->@light",
                    stage_a_passed=ok_loc,
                    stage_b_passed=ok_loc,
                )
            except Exception as exc:
                exec_box["error"] = str(exc)
                return _CoreTaskReport(
                    task_id=task_id,
                    agent_id="rick",
                    character_id=exec_box["active_char"],
                    provider_mode="ollama",
                    runtime_core=core.runtime_core,
                    prompt=prompt,
                    worker_status="Failed",
                    final_status="Failed",
                    summary=f"Fehler: {exc}",
                    tool_used=tool_used,
                    executed_handler="rick_worker.py",
                    problem_reason=str(exc),
                    reported_via="@rick->@light",
                    stage_a_passed=False,
                    stage_b_passed=False,
                )

        req_swap_id = target_role if target_role != "edge_infra_guardian" else ""
        scoped = core.run_task_scoped(
            task_id=task_id,
            prompt=prompt,
            handler_fn=_rick_scoped_handler,
            requested_character_id=req_swap_id,
        )
        cleanup = scoped.get("cleanup") if isinstance(scoped, dict) else {}
        if exec_box["swapped"] or (isinstance(cleanup, dict) and cleanup.get("was_swapped")):
            _post_leitstand_best_effort(
                "/api/leitstand/characters/revert",
                {"agent": "rick", "task_id": task_id, "reason": "finally_cleanup"},
            )
        if isinstance(scoped.get("swap"), dict) and not scoped["swap"].get("approved"):
            result["status"] = "Blocked"
            result["exit_code"] = 2
            result["error"] = str(scoped["swap"].get("reason") or "Rollenwechsel abgelehnt")
            result["output"] = result["error"]
        elif exec_box["error"]:
            result["status"] = "Failed"
            result["exit_code"] = 1
            result["error"] = exec_box["error"]
            result["output"] = f"Fehler: {exec_box['error']}"
        elif isinstance(exec_box["res"], dict):
            result.update(exec_box["res"])
        result["character_id"] = str(exec_box["active_char"])
        result["character_swapped"] = bool(exec_box["swapped"])
        result["ephemeral_wiped"] = bool((scoped.get("report") or {}).get("ephemeral_wiped", True))
    else:
        try:
            result.update(_execute_rick_action(eff_action, task, sender, prompt))
        except Exception as exc:
            result["status"] = "Failed"
            result["exit_code"] = 1
            result["error"] = str(exc)
            result["output"] = f"Fehler: {exc}"

    ingest_res = _post_leitstand_best_effort(
        "/api/leitstand/ingest",
        {
            "task_id": task_id,
            "agent_id": "rick",
            "character_id": str(result.get("character_id") or "edge_infra_guardian"),
            "host_node": "StrikerPi (192.168.178.86)",
            "runtime_core": runtime_core,
            "provider_mode": "ollama",
            "action": eff_action,
            "prompt": prompt,
            "worker_status": result["status"] if result["status"] != "Ignored" else "Unsupported",
            "stage_a_passed": result["status"] == "Success",
            "stage_b_passed": result["status"] == "Success",
            "tool_used": tool_used,
            "executed_handler": "rick_worker.py",
            "summary": str(result.get("output") or result.get("message") or result["status"]),
            "problem_reason": str(result.get("error") or ""),
            "reported_via": "@rick->@light",
            "character_swapped": bool(result.get("character_swapped", False)),
            "ephemeral_wiped": bool(result.get("ephemeral_wiped", True)),
        },
    )
    result["leitstand_confirmed"] = bool(ingest_res.get("leitstand_confirmed", False))

    OUTBOX_DIR.mkdir(parents=True, exist_ok=True)
    out_file = OUTBOX_DIR / f"result_{task_id}.json"
    out_file.write_text(json.dumps(result, indent=2), encoding="utf-8")
    task_path.unlink(missing_ok=True)
    log(f"Task {task_id} abgeschlossen -> {out_file.name} ({result['status']}, role={result['character_id']})")


def is_rick_paused() -> bool:
    try:
        with urlopen(f"{LEITSTAND_API}/api/approvals/state", timeout=2.0) as resp:
            st = json.loads(resp.read().decode("utf-8"))
            pol = st.get("policy") if isinstance(st.get("policy"), dict) else {}
            if pol.get("agents_paused") is True:
                return True
            ag_states = pol.get("agent_states") if isinstance(pol.get("agent_states"), dict) else {}
            if str(ag_states.get("rick", "active")).lower() in ("paused", "disabled"):
                return True
    except Exception:
        pass
    return False


def main() -> None:
    INBOX_DIR.mkdir(parents=True, exist_ok=True)
    OUTBOX_DIR.mkdir(parents=True, exist_ok=True)
    LOG_DIR.mkdir(parents=True, exist_ok=True)
    log("Rick Agent Worker gestartet (StrikerPi 192.168.178.86, FrozenAgentCore aktiv).")

    last_status = 0.0
    while True:
        now = time.monotonic()
        if now - last_status >= 15.0:
            try:
                write_status()
            except Exception as exc:
                log(f"Status-Fehler: {exc}")
            last_status = now

        if not is_rick_paused():
            for item in sorted(INBOX_DIR.iterdir()):
                if item.is_file() and item.suffix in (".json", ".txt"):
                    handle_task(item)

        time.sleep(2.0)


if __name__ == "__main__":
    main()
