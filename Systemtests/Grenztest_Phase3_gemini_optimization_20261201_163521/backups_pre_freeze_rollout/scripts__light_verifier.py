#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Unabhängige 2-Stufen-QA- & Funktionsprüfungs-Engine für @light (`light_verifier.py`)
=====================================================================================
Prüft jedes Ergebnis eines untergeordneten Workers (@rig / @dark) oder von @light
eigenständig gegen:
  - Stufe A (Real-State-Test): Ist die Funktion/Änderung im realen System wirksam?
  - Stufe B (Clean-Path-Test): Wurde ein registriertes Werkzeug aus toolbox.json
    sauber ausgeführt (ohne Schein-Success, Platzhalter-Echo oder Workaround)?

Schreibt bei `--record-leitstand` das vollständige Urteil (VerifiedSuccess ebenso
wie VerificationFailed, MissingCapability, Unsupported, Failed) in `leitstand_protocol.py`.

Nur Python-Standardbibliothek (kompatibel mit SimRacer Python 3.11).
"""

from __future__ import annotations

import argparse
import base64
import json
import os
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple
from urllib.request import Request, urlopen

CREATE_NO_WINDOW = 0x08000000 if os.name == "nt" else 0

SCRIPT_DIR = Path(__file__).resolve().parent
AGENTS_DIR = SCRIPT_DIR.parent / "agents"
for _p in (str(SCRIPT_DIR), str(AGENTS_DIR)):
    if _p not in sys.path:
        sys.path.insert(0, _p)

import leitstand_protocol  # noqa: E402

try:
    from core.leitstand_auth import sign_leitstand_request  # type: ignore  # noqa: E402
except Exception:
    sign_leitstand_request = None  # type: ignore[assignment]

DEFAULT_LEITSTAND_API = os.environ.get("LEITSTAND_API_URL", "http://192.168.178.86:8080").rstrip("/")

DUMMY_ECHO_MARKERS = (
    "auftrag mit general-freigabe ausgefuehrt:",
    "empfangen und registriert.",
    "dummy",
    "simuliert ohne ausfuehrung",
)


def _normalize_worker(worker: str) -> str:
    w = str(worker or "").strip().lower().lstrip("@")
    if w in ("general", "general_sim", "general-sim"):
        return "general-sim"
    return w


def _agent_rel_dir(agent: str) -> str:
    ag = _normalize_worker(agent)
    if ag == "dark":
        return "sandbox"
    if ag == "general-sim":
        return "host/general"
    return f"host/{ag}"


def _load_worker_toolbox(shared_root: Path, worker: str) -> Dict[str, Any]:
    p = shared_root / "memories" / _agent_rel_dir(worker) / "toolbox.json"
    if not p.exists():
        return {"tools": []}
    try:
        return json.loads(p.read_text(encoding="utf-8-sig"))
    except Exception:
        return {"tools": []}


def _run_ps_query(ps_code: str, timeout: int = 10) -> str:
    encoded = base64.b64encode(ps_code.encode("utf-16le")).decode("ascii")
    res = subprocess.run(
        ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-EncodedCommand", encoded],
        capture_output=True,
        text=True,
        timeout=timeout,
        creationflags=CREATE_NO_WINDOW,
        errors="replace",
    )
    return (res.stdout or "").strip()


def _verify_stage_a_real_state(
    shared_root: Path,
    worker: str,
    res_obj: Dict[str, Any],
) -> Tuple[bool, List[str]]:
    checks: List[str] = []
    handler = str(res_obj.get("executed_handler") or "").lower()
    tool_used = str(res_obj.get("tool_used") or "").lower()
    out_txt = str(res_obj.get("output") or res_obj.get("raw_output") or "")
    after = res_obj.get("after") if isinstance(res_obj.get("after"), dict) else {}

    # 1. Display / ClearType / NVIDIA Prüfung unabhängig per eigener Registry/nvidia-smi-Abfrage
    if "rig_display_tuner" in handler or tool_used in ("inspect_display_and_nvidia", "apply_display_sharpness_profile"):
        if os.name == "nt":
            try:
                live_raw = _run_ps_query(
                    "$d = Get-ItemProperty 'HKCU:\\Control Panel\\Desktop';"
                    "$av = Get-ItemProperty 'HKCU:\\Software\\Microsoft\\Avalon.Graphics\\DISPLAY1' -ErrorAction SilentlyContinue;"
                    "$nv = (nvidia-smi --query-gpu=name --format=csv,noheader 2>$null | Select-Object -First 1);"
                    "[ordered]@{ font_smoothing=[string]$d.FontSmoothing; font_smoothing_type=$d.FontSmoothingType; font_smoothing_gamma=$d.FontSmoothingGamma; avalon_cleartype_level=if($av){$av.ClearTypeLevel}else{$null}; gpu=[string]$nv } | ConvertTo-Json -Compress"
                )
                live = json.loads(live_raw) if live_raw else {}
                checks.append(
                    f"Real-State Registry FontSmoothing={live.get('font_smoothing')}, Type={live.get('font_smoothing_type')}, Gamma={live.get('font_smoothing_gamma')}, AvalonCT={live.get('avalon_cleartype_level')}, GPU={live.get('gpu')}"
                )
                if not live:
                    return False, checks + ["FAIL: Live-Display-Registry nicht abrufbar"]
                expected_fs = after.get("font_smoothing") or (after.get("windows_display") or {}).get("font_smoothing")
                if expected_fs is not None and str(expected_fs) != str(live.get("font_smoothing")):
                    return False, checks + [
                        f"FAIL: Gemeldetes FontSmoothing '{expected_fs}' weicht vom realen Wert '{live.get('font_smoothing')}' ab"
                    ]
                if tool_used == "apply_display_sharpness_profile" and not res_obj.get("dry_run"):
                    if after.get("font_smoothing_gamma") is not None and str(after.get("font_smoothing_gamma")) != str(live.get("font_smoothing_gamma")):
                        return False, checks + [
                            f"FAIL: Gemeldetes FontSmoothingGamma '{after.get('font_smoothing_gamma')}' != real '{live.get('font_smoothing_gamma')}'"
                        ]
                    if after.get("avalon_cleartype_level") is not None and str(after.get("avalon_cleartype_level")) != str(live.get("avalon_cleartype_level")):
                        return False, checks + [
                            f"FAIL: Gemeldetes ClearTypeLevel '{after.get('avalon_cleartype_level')}' != real '{live.get('avalon_cleartype_level')}'"
                        ]
                    bk_file = str(res_obj.get("backup_file") or "").strip()
                    if not bk_file or not Path(bk_file).exists():
                        return False, checks + [f"FAIL: Backup-Datei fehlt: '{bk_file}'"]
                    checks.append(f"PASS: Backup verifiziert unter {bk_file}")
                if not live.get("gpu"):
                    return False, checks + ["FAIL: nvidia-smi lieferte keine aktive GPU"]
                return True, checks
            except Exception as exc:
                return False, checks + [f"FAIL: Real-State Display-Check Fehler: {exc}"]
        checks.append("Non-Windows Umgebung: Display-Check übersprungen")
        return True, checks

    # 2. VR Stufe-3 Fixes / CSP Presets -> harte Black-Eye-Invariante & reale Dateien prüfen
    if "rig_apply_vr_fixes" in handler or "csp" in handler or "preset" in tool_used:
        vr_tweaks = Path(r"C:\Users\Mike\Documents\Assetto Corsa\cfg\extension\vr_tweaks.ini")
        if vr_tweaks.exists():
            txt = vr_tweaks.read_text(encoding="utf-8", errors="replace")
            if "SINGLE_PASS_STEREO_REAL=1" in txt or "USE_VRS=1" in txt:
                return False, checks + ["FAIL: VR-Sicherheitsinvariante verletzt (SINGLE_PASS_STEREO_REAL=1 oder USE_VRS=1)!"]
            checks.append("PASS: vr_tweaks.ini frei von Black-Eye-Flags")
        checks.append("PASS: VR/CSP-Handler-Ausgabe geprüft")
        return len(out_txt.strip()) > 15, checks

    # 3. Host-Session (race.ini) -> echte race.ini gegenlesen
    if "manage-simracer-session" in handler or tool_used == "manage_sim_session":
        race_ini = Path(r"C:\Users\Mike\Documents\Assetto Corsa\cfg\race.ini")
        if race_ini.exists():
            ini_txt = race_ini.read_text(encoding="utf-8", errors="replace")
            has_model = "MODEL=" in ini_txt
            has_track = "TRACK=" in ini_txt
            checks.append(f"race.ini vorhanden (MODEL={has_model}, TRACK={has_track})")
            return (has_model and has_track), checks
        return False, ["FAIL: Host race.ini nicht gefunden"]

    # 4. Dark Sandbox-Status / Runner-Tasks -> dark-status.json + Exit-Code prüfen
    if worker == "dark" or "runner.ps1" in handler:
        exit_code = res_obj.get("exit_code")
        dark_status = shared_root / "agents" / "dark" / "dark-status.json"
        if exit_code not in (None, 0):
            return False, [f"FAIL: Dark exit_code={exit_code}"]
        if dark_status.exists():
            checks.append(f"PASS: dark-status.json vorhanden ({dark_status.stat().st_size} Bytes)")
        if len(out_txt.strip()) < 10:
            return False, checks + ["FAIL: Leere Ausgabe von @dark"]
        checks.append("PASS: @dark Exit-Code 0 & Ausgabe verifiziert")
        return True, checks

    # 5. rig-hub.ps1 / rig_ollama_vr_analyzer.py / docker ps
    if any(k in handler for k in ("rig-hub", "rig_ollama_vr_analyzer", "docker")):
        if len(out_txt.strip()) < 20:
            return False, [f"FAIL: Zu kurze Ausgabe für '{handler}'"]
        checks.append(f"PASS: Reale Systemausgabe von '{handler}' ({len(out_txt.strip())} Zeichen)")
        return True, checks

    # 6. Lenkrad- & Force-Feedback-Verletzungsschutz (rig_wheel_safety_guard.py)
    if "rig_wheel_safety_guard" in handler or tool_used in ("inspect_wheel_ffb_safety", "propose_or_apply_wheel_ffb_setting"):
        guard_py = shared_root / "scripts" / "rig_wheel_safety_guard.py"
        if not guard_py.exists():
            return False, ["FAIL: rig_wheel_safety_guard.py nicht gefunden"]
        live_raw = subprocess.run(
            [sys.executable or "python", str(guard_py), "--mode", "inspect"],
            capture_output=True,
            text=True,
            timeout=15,
            creationflags=CREATE_NO_WINDOW,
            errors="replace",
        ).stdout
        f_b = live_raw.find("{")
        l_b = live_raw.rfind("}")
        live_obj = json.loads(live_raw[f_b : l_b + 1]) if (f_b != -1 and l_b > f_b) else {}
        live_params = live_obj.get("before") or {}
        live_gate = live_obj.get("vehicle_interlock") or {}
        live_inj = live_obj.get("injury_safety") or {}
        if not live_params:
            return False, ["FAIL: Real-State Lenkrad-/FFB-Inspektion lieferte keine Ist-Daten"]
        checks.append(
            f"Real-State Wheel/FFB FF_GAIN={live_params.get('ff_gain')}, WHEEL_MAX_NM={live_params.get('wheel_max_nm')}, "
            f"eff={live_params.get('effective_nm')} Nm, Gate={live_gate.get('gate_code')}"
        )
        if tool_used == "inspect_wheel_ffb_safety":
            if after.get("ff_gain") is not None and abs(float(after["ff_gain"]) - float(live_params.get("ff_gain", 0.0))) > 0.01:
                return False, checks + [f"FAIL: Gemeldetes FF_GAIN {after.get('ff_gain')} != real {live_params.get('ff_gain')}"]
            return True, checks

        # Für mutierende Lenkrad-/FFB-Aktionen (propose_or_apply_wheel_ffb_setting):
        if worker != "rig":
            return False, checks + ["FAIL: Nur @rig darf nach manueller Pitwall-Freigabe FFB-Parameter ändern"]
        if tool_used == "propose_or_apply_wheel_ffb_setting" or res_obj.get("changes"):
            if live_gate.get("live_session_active", True):
                return False, checks + [f"FAIL: Aktive Session erkannt ({live_gate.get('gate_code')}) – Lenkrad-Schreibzugriff absolut gesperrt!"]
            if not live_inj.get("injury_safety_passed", False):
                return False, checks + ["FAIL: Aktuelle Lenkrad-/FFB-Werte verletzen Anti-Kickback-Grenzen"]
            bk_file = str(res_obj.get("backup_file") or "").strip()
            if not bk_file or not Path(bk_file).exists():
                return False, checks + [f"FAIL: Lenkrad-Backup-Datei fehlt: '{bk_file}'"]
            checks.append(f"PASS: Backup verifiziert unter {bk_file}")

            rcpt_file = str(res_obj.get("driver_receipt_file") or "").strip()
            if not rcpt_file or not Path(rcpt_file).exists():
                return False, checks + [f"FAIL: Fahrer-Freigabe-Quittung fehlt: '{rcpt_file}'"]
            try:
                rcpt = json.loads(Path(rcpt_file).read_text(encoding="utf-8-sig"))
            except Exception as exc:
                return False, checks + [f"FAIL: Fahrer-Quittung unlesbar: {exc}"]
            if not (
                rcpt.get("manual_release_verified") is True
                and rcpt.get("no_active_session_verified") is True
                and rcpt.get("driver_informed_and_confirmed") is True
                and rcpt.get("injury_safety_check_passed") is True
            ):
                return False, checks + [
                    "FAIL: Fahrer-Quittung belegt nicht alle 4 Pflichtprüfungen (manuelle Pitwall-Freigabe, Offline ohne Session, Fahrer-Bestätigung, Anti-Kickback)"
                ]
            checks.append(f"PASS: Manuelle Pitwall-Freigabe & Fahrer-Quittung verifiziert ({rcpt_file})")
            return True, checks
        return False, checks + ["FAIL: Unbekannte schreibende Lenkrad-Aktion blockiert"]

    # 7. Edge-, Pitwall-, QA- & Leitstand-Agenten (@rick, @sarah, @light, @general-sim)
    if worker in ("rick", "sarah", "light", "general-sim") or any(
        k in handler for k in ("rick_worker", "sarah_", "leitstand_protocol", "leitstand_db", "light_verifier")
    ):
        exit_code = res_obj.get("exit_code")
        if exit_code not in (None, 0):
            return False, [f"FAIL: @{worker} exit_code={exit_code}"]
        if len(out_txt.strip()) < 10 and not str(res_obj.get("summary") or "").strip():
            return False, checks + [f"FAIL: Leere Systemausgabe von @{worker}"]
        checks.append(f"PASS: @{worker} Handler '{handler or tool_used}' Exit-Code 0 & reale Ausgabe verifiziert")
        return True, checks

    return False, [f"FAIL: Kein unabhängiger Real-State-Verifier für Handler '{handler}' definiert"]


def _post_to_general_sim_leitstand(
    leitstand_api_url: str,
    payload: Dict[str, Any],
    timeout_s: float = 6.0,
) -> Dict[str, Any]:
    base = (leitstand_api_url or DEFAULT_LEITSTAND_API).rstrip("/")
    path = "/api/leitstand/ingest"
    url = f"{base}{path}"
    body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
    headers = {"Content-Type": "application/json; charset=utf-8", "Accept": "application/json"}
    if sign_leitstand_request is not None:
        headers.update(sign_leitstand_request("POST", path, body, agent_id=str(payload.get("reported_via") or "light")))
    req = Request(
        url,
        data=body,
        headers=headers,
        method="POST",
    )
    try:
        with urlopen(req, timeout=timeout_s) as resp:
            obj = json.loads(resp.read().decode("utf-8"))
        if isinstance(obj, dict):
            return obj
        return {"ok": False, "leitstand_confirmed": False, "problem_reason": "Ungueltige JSON-Antwort vom Leitstand"}
    except Exception as exc:
        return {"ok": False, "leitstand_confirmed": False, "problem_reason": f"Leitstand ({url}) nicht erreichbar: {exc}"}


def _verify_stage_b_clean_path(
    shared_root: Path,
    worker: str,
    res_obj: Dict[str, Any],
) -> Tuple[bool, List[str]]:
    checks: List[str] = []
    handler = str(res_obj.get("executed_handler") or "").strip()
    tool_used = str(res_obj.get("tool_used") or "").strip()
    out_low = str(res_obj.get("output") or res_obj.get("summary") or "").lower()

    if not handler and not tool_used:
        return False, ["FAIL: Weder executed_handler noch tool_used angegeben (Verdacht auf Dummy-Erfolg)"]

    for marker in DUMMY_ECHO_MARKERS:
        if marker in out_low:
            return False, [f"FAIL: Verbotenes Schein-Erfolg-Echo erkannt ('{marker}')"]
    checks.append("PASS: Kein Dummy-Echo-Muster erkannt")

    toolbox = _load_worker_toolbox(shared_root, worker)
    registered_tools = {str(t.get("name")): t for t in toolbox.get("tools", []) if t.get("status") == "active"}
    registered_handlers = {str(t.get("handler_path", "")).lower() for t in toolbox.get("tools", [])}

    in_toolbox = False
    if tool_used and tool_used in registered_tools:
        in_toolbox = True
    elif handler:
        h_low = handler.lower()
        in_toolbox = any(h_low in hp for hp in registered_handlers)

    if not in_toolbox:
        return False, checks + [f"FAIL: Werkzeug '{tool_used or handler}' ist nicht im aktiven Werkzeugkoffer von @{worker} registriert"]
    checks.append(f"PASS: Werkzeug '{tool_used or handler}' im aktiven Werkzeugkoffer von @{worker} registriert")

    # Mutating-Tools müssen Änderungen oder before/after dokumentieren
    t_spec = registered_tools.get(tool_used) or {}
    if str(t_spec.get("risk_class", "")).lower() == "mutating":
        has_ev = bool(res_obj.get("changes")) or (bool(res_obj.get("before")) and bool(res_obj.get("after")))
        if not has_ev:
            return False, checks + ["FAIL: Mutating-Werkzeug ohne before/after oder changes-Liste"]
        checks.append("PASS: Vorher/Nachher-Evidenz für mutating-Werkzeug vorhanden")

    return True, checks


def verify_result(
    shared_root: Path,
    task_id: str,
    worker: str,
    res_obj: Dict[str, Any],
    prompt: str = "",
    requester: str = "LightConsole",
    approval_id: str = "",
    chain: Optional[List[str]] = None,
    source_file: str = "",
    leitstand_api_url: str = DEFAULT_LEITSTAND_API,
    confirm_with_leitstand: bool = True,
) -> Dict[str, Any]:
    worker = _normalize_worker(worker)
    raw_status = str(res_obj.get("status") or "Failed")
    norm_worker_status = raw_status
    if raw_status == "Success":
        norm_worker_status = "Executed"
    elif raw_status == "Ignored":
        norm_worker_status = "Unsupported"

    toolbox = _load_worker_toolbox(shared_root, worker)
    default_checked = [str(t["name"]) for t in toolbox.get("tools", []) if t.get("status") == "active"]

    prompt_val = prompt or str(res_obj.get("prompt") or "")
    hw_default = (
        "Win11-Sandbox (192.168.178.68:2222)"
        if worker == "dark"
        else (
            "StrikerPi (192.168.178.86)"
            if worker in ("rick", "general-sim")
            else ("Archibald (192.168.178.98)" if worker == "sarah" else "SimRacer (192.168.178.68)")
        )
    )
    hw_node = str(res_obj.get("hardware_node") or hw_default)
    use_chain = chain or (["General_SIM", "@light"] + ([f"@{worker}"] if worker != "light" else []))

    def _build_ingest_body(stage_a: bool, stage_b: bool, final_st: str, err_c: str, summ: str, prob: str) -> Dict[str, Any]:
        return {
            "task_id": task_id,
            "agent_id": worker,
            "character_id": str(res_obj.get("character_id") or ""),
            "host_node": hw_node,
            "hardware_node": hw_node,
            "runtime_core": str(res_obj.get("runtime_core") or "stdlib_fallback"),
            "provider_mode": str(res_obj.get("llm_provider") or res_obj.get("provider_mode") or "ollama"),
            "action": str(res_obj.get("action") or "ProcessPrompt"),
            "prompt": prompt_val,
            "worker_status": norm_worker_status,
            "status": final_st,
            "stage_a_passed": bool(stage_a),
            "stage_b_passed": bool(stage_b),
            "tool_used": str(res_obj.get("tool_used") or ""),
            "executed_handler": str(res_obj.get("executed_handler") or ""),
            "summary": summ,
            "output": str(res_obj.get("raw_output") or res_obj.get("output") or "")[:4000],
            "problem_reason": prob,
            "error_code": err_c,
            "reported_via": "@light",
            "ephemeral_wiped": bool(res_obj.get("ephemeral_wiped", False)),
            "missing_tools": [str(x) for x in (res_obj.get("missing_tools") or [])],
        }

    # Fall 1: Worker meldet bereits Ehrlichen Fehler / fehlende Fähigkeit / Ablehnung
    if norm_worker_status in ("MissingCapability", "Unsupported", "Blocked", "Rejected", "Failed"):
        err_code = str(res_obj.get("error_code") or "").strip().upper()
        if not err_code:
            if norm_worker_status == "MissingCapability":
                err_code = "TOOL_MISSING"
            elif norm_worker_status == "Unsupported":
                err_code = "PROMPT_UNIDENTIFIED"
            elif norm_worker_status in ("Blocked", "Rejected"):
                err_code = "COMPETENCY_MISSING"
            else:
                err_code = "EXECUTION_ERROR"

        proposal = res_obj.get("ollama_extension_proposal")
        if not proposal and err_code in ("TOOL_MISSING", "PROMPT_UNIDENTIFIED"):
            proposal = {
                "tool_name": f"{worker}_new_capability",
                "target_agent": worker,
                "description": f"Erweiterung für nicht unterstützten Auftrag: {prompt_val[:180]}",
                "parameters": ["target", "dry_run"],
                "risk_class": "read_only",
                "priming_addition": f"Erweitere @{worker} toolbox.json & TOOLBOX.md um passenden Intent/Handler.",
                "verification_check": "@light prüft reale Zielwirkung + Vorher/Nachher-Evidenz.",
            }

        gap_summary = str(res_obj.get("summary") or res_obj.get("output") or f"@{worker} meldete {norm_worker_status}.")
        if confirm_with_leitstand:
            _post_to_general_sim_leitstand(
                leitstand_api_url,
                _build_ingest_body(False, True, norm_worker_status, err_code, gap_summary, gap_summary),
            )

        return {
            "task_id": task_id,
            "timestamp": str(res_obj.get("timestamp") or datetime.now(timezone.utc).astimezone().isoformat()),
            "chain": use_chain,
            "agent": worker,
            "delegated_to": worker if worker != "light" else "",
            "requester": requester,
            "hardware_node": hw_node,
            "action": str(res_obj.get("action") or "ProcessPrompt"),
            "prompt": prompt_val,
            "approval_id": approval_id,
            "worker_status": raw_status,
            "final_status": norm_worker_status,
            "error_code": err_code,
            "leitstand_confirmed": False,
            "problem_reason": gap_summary,
            "reported_via": "@light",
            "character_id": str(res_obj.get("character_id") or ""),
            "executed_handler": res_obj.get("executed_handler"),
            "tool_used": res_obj.get("tool_used"),
            "summary": str(res_obj.get("summary") or res_obj.get("output") or f"@{worker} meldete {norm_worker_status}."),
            "before": res_obj.get("before") if isinstance(res_obj.get("before"), dict) else {},
            "after": res_obj.get("after") if isinstance(res_obj.get("after"), dict) else {},
            "changes": res_obj.get("changes") if isinstance(res_obj.get("changes"), list) else [],
            "verification": {
                "verdict": norm_worker_status,
                "stage_a_real_state": {"passed": False, "checks": [f"Worker-Status '{norm_worker_status}' direkt übernommen (kein Schein-Erfolg)."]},
                "stage_b_clean_path": {"passed": True, "checks": ["Ehrliche Gap-/Fehler-Meldung ohne Dummy-Success."]},
            },
            "checked_tools": res_obj.get("checked_tools") or default_checked,
            "missing_tools": res_obj.get("missing_tools") or ([] if err_code not in ("TOOL_MISSING",) else [f"handler_for_{worker}"]),
            "missing_competencies": res_obj.get("missing_competencies") or [],
            "ollama_extension_proposal": proposal,
            "safety_gate": res_obj.get("safety_gate"),
            "vehicle_interlock": res_obj.get("vehicle_interlock"),
            "driver_force_briefing": res_obj.get("driver_force_briefing"),
            "driver_consent_request": res_obj.get("driver_consent_request"),
            "raw_output": str(res_obj.get("raw_output") or res_obj.get("output") or "")[:8000],
            "source_file": source_file,
        }

    # Fall 2: Worker meldet Ausführung (Executed / Success) -> harte 2-Stufen-Prüfung durch @light
    stage_a_ok, stage_a_checks = _verify_stage_a_real_state(shared_root, worker, res_obj)
    stage_b_ok, stage_b_checks = _verify_stage_b_clean_path(shared_root, worker, res_obj)

    leitstand_confirmed = False
    leitstand_reply: Dict[str, Any] = {}
    problem_reason = ""
    if stage_a_ok and stage_b_ok:
        base_summary = str(res_obj.get("summary") or f"@{worker} Ausfuehrung durch @light 2-Stufen-QA verifiziert.")
        if confirm_with_leitstand:
            leitstand_reply = _post_to_general_sim_leitstand(
                leitstand_api_url,
                _build_ingest_body(True, True, "VerifiedSuccess", "NONE", base_summary, ""),
            )
            if leitstand_reply.get("leitstand_confirmed") is True:
                final_status = "VerifiedSuccess"
                err_code = "NONE"
                summary = base_summary
                missing_comp = []
                leitstand_confirmed = True
            else:
                final_status = "VerificationFailed"
                err_code = "VERIFICATION_FAILED"
                problem_reason = str(leitstand_reply.get("problem_reason") or "Leitstand-Bestaetigung durch General Sim verweigert/ausgeblieben.")
                summary = f"Leitstand-Rueckmeldung nicht bestaetigt: {problem_reason}"
                missing_comp = ["Verbindliche Leitstand-Bestaetigung durch General Sim"]
        else:
            final_status = "VerificationFailed"
            err_code = "VERIFICATION_FAILED"
            problem_reason = "Remote-Leitstand-Bestaetigung deaktiviert (--no-remote-confirm)."
            summary = problem_reason
            missing_comp = ["Verbindliche Leitstand-Bestaetigung durch General Sim"]
    else:
        final_status = "VerificationFailed"
        err_code = "VERIFICATION_FAILED"
        failed_reasons = [c for c in (stage_a_checks + stage_b_checks) if c.startswith("FAIL:")]
        problem_reason = " | ".join(failed_reasons) or "Verifikation nicht bestanden"
        summary = "Light-2-Stufen-QA fehlgeschlagen: " + problem_reason
        missing_comp = ["Verifizierbarer Werkzeug-Pfad mit messbarer Systemwirkung"]
        if confirm_with_leitstand:
            leitstand_reply = _post_to_general_sim_leitstand(
                leitstand_api_url,
                _build_ingest_body(stage_a_ok, stage_b_ok, final_status, err_code, summary, problem_reason),
            )

    return {
        "task_id": task_id,
        "timestamp": str(res_obj.get("timestamp") or datetime.now(timezone.utc).astimezone().isoformat()),
        "chain": use_chain,
        "agent": worker,
        "delegated_to": worker if worker != "light" else "",
        "requester": requester,
        "hardware_node": hw_node,
        "action": str(res_obj.get("action") or "ProcessPrompt"),
        "prompt": prompt_val,
        "approval_id": approval_id,
        "worker_status": raw_status,
        "final_status": final_status,
        "error_code": err_code,
        "leitstand_confirmed": leitstand_confirmed,
        "leitstand_ingest_response": leitstand_reply,
        "problem_reason": problem_reason,
        "reported_via": "@light",
        "character_id": str(res_obj.get("character_id") or ""),
        "executed_handler": res_obj.get("executed_handler"),
        "tool_used": res_obj.get("tool_used"),
        "summary": summary,
        "before": res_obj.get("before") if isinstance(res_obj.get("before"), dict) else {},
        "after": res_obj.get("after") if isinstance(res_obj.get("after"), dict) else {},
        "changes": res_obj.get("changes") if isinstance(res_obj.get("changes"), list) else [],
        "verification": {
            "verdict": final_status,
            "stage_a_real_state": {"passed": stage_a_ok, "checks": stage_a_checks},
            "stage_b_clean_path": {"passed": stage_b_ok, "checks": stage_b_checks},
        },
        "checked_tools": res_obj.get("checked_tools") or default_checked,
        "missing_tools": res_obj.get("missing_tools") or [],
        "missing_competencies": missing_comp,
        "ollama_extension_proposal": res_obj.get("ollama_extension_proposal"),
        "backup_file": res_obj.get("backup_file"),
        "driver_receipt_file": res_obj.get("driver_receipt_file"),
        "driver_force_briefing": res_obj.get("driver_force_briefing"),
        "vehicle_interlock": res_obj.get("vehicle_interlock"),
        "raw_output": str(res_obj.get("raw_output") or res_obj.get("output") or "")[:8000],
        "source_file": source_file,
    }


def main() -> int:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            try:
                stream.reconfigure(encoding="utf-8", errors="replace")
            except Exception:
                pass
    parser = argparse.ArgumentParser(description="Unabhängige 2-Stufen-QA für @light")
    parser.add_argument("--task-id", required=True)
    parser.add_argument("--worker", required=True, choices=("general-sim", "general", "light", "rig", "dark", "sarah", "rick"))
    parser.add_argument("--result-file", required=True)
    parser.add_argument("--prompt", default="")
    parser.add_argument("--requester", default="LightConsole")
    parser.add_argument("--approval-id", default="")
    parser.add_argument("--chain", default="")
    parser.add_argument("--leitstand-url", default=DEFAULT_LEITSTAND_API)
    parser.add_argument("--no-remote-confirm", action="store_true")
    parser.add_argument("--record-leitstand", action="store_true")
    args = parser.parse_args()

    shared_root = leitstand_protocol.resolve_shared_root()
    res_path = Path(args.result_file)
    for _ in range(5):
        if res_path.exists():
            break
        time.sleep(0.1)
    if not res_path.exists():
        print(json.dumps({"final_status": "VerificationFailed", "error_code": "EXECUTION_ERROR", "leitstand_confirmed": False, "summary": f"Result-Datei fehlt: {res_path}"}, ensure_ascii=False))
        return 1

    res_obj = json.loads(res_path.read_text(encoding="utf-8-sig"))
    chain_list = [c.strip() for c in args.chain.split(",") if c.strip()] if args.chain else None
    verified = verify_result(
        shared_root=shared_root,
        task_id=args.task_id,
        worker=args.worker,
        res_obj=res_obj,
        prompt=args.prompt,
        requester=args.requester,
        approval_id=args.approval_id,
        chain=chain_list,
        source_file=str(res_path),
        leitstand_api_url=args.leitstand_url,
        confirm_with_leitstand=(not args.no_remote_confirm),
    )

    if args.record_leitstand:
        rec_info = leitstand_protocol.record_entry(verified, shared_root=shared_root)
        verified["leitstand_record"] = rec_info

    print(json.dumps(verified, indent=2, ensure_ascii=False))
    return 0 if verified["final_status"] == "VerifiedSuccess" else 2


if __name__ == "__main__":
    raise SystemExit(main())
