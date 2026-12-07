#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Lab 03 Lernmodul: Sandbox-Rollen, §4-Freeze-Interlocks, Magazin-Swaps & SQLite v5 Versionierung
==================================================================================================
Eigenstaendiges, schreibgeschuetzt/temp-basiertes Python-Lernskript fuer `git-labor/labs/03_python/`.
Veranschaulicht die Python-Architektur hinter:
  - `ac-sandbox/shared/agents/core/` (FrozenAgentCore, §4-Guards, {{TOKEN}}-Pfade, HMAC v2)
  - `ac-sandbox/shared/agents/dark/` (9 Start-Examples, Dojo, Werkstatt `'In Bearbeitung'`)
  - `strikerpi-hub/general-sim/leitstand_db.py` (Schema v5: `character_versions` + `role_work_journal` FTS5)

Ausfuehren im lokalen Workspace (ohne Produktivdaten oder Keys anzufassen):
  uv run python labs/03_python/sandbox_roles_freeze_db_lab.py
"""

from __future__ import annotations

import difflib
import hashlib
import hmac
import json
import re
import sqlite3
import tempfile
import uuid
from contextlib import closing, contextmanager
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Iterator


IMMUTABLE_CORE_NAMES: tuple[str, ...] = (
    "agents.md",
    "skill.md",
    "agent_core_framework.py",
    "character_model.py",
    "dark_character_dojo.py",
    "character_manifest.sha256.json",
    "leitstand.db",
)

HOST_TOKEN_PROFILES: dict[str, dict[str, str]] = {
    "sandbox": {"SHARED_ROOT": r"\\host.lan\Data", "AC_ROOT": r"C:\AssettoCorsa"},
    "simracer": {"SHARED_ROOT": r"C:\ac-sandbox\shared", "AC_ROOT": r"C:\Program Files (x86)\Steam\steamapps\common\assettocorsa"},
    "strikerpi": {"SHARED_ROOT": "/opt/general-sim", "AC_ROOT": "/opt/general-sim/ac_readonly"},
}

HARDCODED_PATH_RE = re.compile(r"(?:[A-Za-z]:\\Users\\(?:Mike|strik|Docker)|\\\\host\.lan\\Data)", re.IGNORECASE)


@dataclass(frozen=True)
class CharacterRoleSpec:
    """Unveraenderliches Rollen-Wert-Objekt analog zu `AgentCharacter`."""

    character_id: str
    job_name: str
    default_for_agent: str
    allowed_hosts: tuple[str, ...]
    toolbox_tool_ids: tuple[str, ...]
    skills_paths: tuple[str, ...]


def canonical_char_sha256(role: dict[str, Any]) -> str:
    """Deterministischer SHA-256 Digest (schluesselreihenfolge-unabhaengig)."""
    canonical = json.dumps(role, sort_keys=True, ensure_ascii=False, separators=(",", ":"))
    return hashlib.sha256(canonical.encode("utf-8")).hexdigest()


def resolve_tokens(text: str, host_node: str) -> str:
    """Loest portable `{{TOKEN}}`-Platzhalter fuer einen Ziel-Host auf."""
    profile = HOST_TOKEN_PROFILES[host_node]
    out = text
    for token, value in profile.items():
        out = out.replace(f"{{{{{token}}}}}", value)
    return out


def check_freeze_access(agent_id: str, host_node: str, target_path: str, active_locks: dict[str, bool]) -> tuple[bool, str]:
    """
    Prueft §4 Change-Freeze + :ro-Schutz + selektive Sandbox-Werkstatt-Freigabe.
    Rueckgabe: `(erlaubt, begruendung)`
    """
    norm = target_path.replace("\\", "/").lower().strip()
    if any(norm.endswith("/" + fn) or norm == fn for fn in IMMUTABLE_CORE_NAMES) or "/agents/core/" in norm:
        return False, "BLOCKED: IMMUTABLE_CORE bleibt immer eingefroren"
    if "original_ac_" in norm:
        return False, "BLOCKED: :ro Original-Mount darf nie beschrieben werden"

    if agent_id == "dark" and host_node in ("sandbox", "ac-sandbox"):
        for cid, is_locked in active_locks.items():
            if is_locked and f"/agents/dark/workshop/{cid.lower()}/working/" in norm:
                return True, f"ALLOWED: Selektive Werkstatt-Freigabe fuer '{cid}' ('In Bearbeitung')"

    if "/memories/characters/" in norm:
        return False, "BLOCKED: §4 Change-Freeze (Rollenverzeichnis nur ueber StrikerPi Dual-Gate Release)"
    if "/agents/dark/workshop/" in norm:
        return False, "BLOCKED: Cross-Agent-/Host-Isolation (Werkstatt nur fuer @dark in sandbox mit Lock 'In Bearbeitung')"
    return True, "ALLOWED: Normaler Projektpfad"


@contextmanager
def scoped_tool_magazine(active_tools: list[str], standby_tools: list[str], needed_tool: str, max_budget: int = 12) -> Iterator[dict[str, Any]]:
    """
    Kontextmanager nach dem Vorbild `agent_ollama_tool_runtime.py`:
    Wechselt genau ein Standby-Tool ein (inkl. Eviction bei vollem 12er Budget)
    und garantiert im `finally`-Block den LIFO-Rueckbau.
    """
    evicted: str | None = None
    swapped_in: str | None = None
    if needed_tool not in active_tools:
        if needed_tool not in standby_tools:
            raise ValueError(f"Unbekanntes Standby-Tool: {needed_tool}")
        if len(active_tools) >= max_budget:
            evicted = active_tools.pop()
            standby_tools.append(evicted)
        standby_tools.remove(needed_tool)
        active_tools.append(needed_tool)
        swapped_in = needed_tool
    try:
        yield {
            "active_count": len(active_tools),
            "swapped_in": swapped_in,
            "evicted": evicted,
        }
    finally:
        if swapped_in is not None:
            active_tools.remove(swapped_in)
            standby_tools.append(swapped_in)
        if evicted is not None:
            standby_tools.remove(evicted)
            active_tools.append(evicted)


def run_sqlite_v5_demo(db_path: Path) -> dict[str, Any]:
    """Baut eine Miniatur-Leitstand-DB (Schema v5) mit Versionierung, Diff & FTS5-Journal auf."""
    with closing(sqlite3.connect(str(db_path))) as conn:
        conn.row_factory = sqlite3.Row
        conn.execute("PRAGMA journal_mode=WAL;")
        conn.executescript(
            """
            CREATE TABLE character_versions (
                version_id TEXT PRIMARY KEY,
                character_id TEXT NOT NULL,
                revision_num INTEGER NOT NULL,
                version_tag TEXT NOT NULL,
                parent_version_id TEXT NOT NULL DEFAULT '',
                created_by TEXT NOT NULL,
                canonical_sha256 TEXT NOT NULL,
                character_snapshot_json TEXT NOT NULL,
                diff_from_parent TEXT NOT NULL DEFAULT '',
                is_current INTEGER NOT NULL DEFAULT 0,
                created_at TEXT NOT NULL
            );
            CREATE TABLE role_work_journal (
                journal_id TEXT PRIMARY KEY,
                character_id TEXT NOT NULL,
                version_id TEXT NOT NULL,
                version_tag TEXT NOT NULL,
                author_agent TEXT NOT NULL,
                entry_type TEXT NOT NULL,
                title TEXT NOT NULL,
                summary TEXT NOT NULL,
                created_at TEXT NOT NULL
            );
            CREATE VIRTUAL TABLE role_work_journal_fts USING fts5(
                journal_id UNINDEXED,
                character_id,
                author_agent,
                entry_type,
                title,
                summary,
                tokenize='unicode61'
            );
            """
        )

        now = datetime.now(timezone.utc).isoformat(timespec="seconds")
        v1_snap = {
            "character_id": "cm_track_architect",
            "skills_paths": ["{{DOC_ROOT}}/06_AC_KN5_Modding/02_track-mipmapping-vr-opt-und-tool-workflow.md"],
            "toolbox_tool_ids": ["analyze_track_kn5_mips", "report_capability_gap"],
        }
        v2_snap = {
            "character_id": "cm_track_architect",
            "skills_paths": ["{{DOC_ROOT}}/06_AC_KN5_Modding/02_track-mipmapping-vr-opt-und-tool-workflow.md"],
            "toolbox_tool_ids": ["analyze_track_kn5_mips", "optimize_track_vr_mips", "lookup_system_docs", "report_capability_gap"],
        }
        diff_txt = "\n".join(
            difflib.unified_diff(
                json.dumps(v1_snap, indent=2, sort_keys=True).splitlines(),
                json.dumps(v2_snap, indent=2, sort_keys=True).splitlines(),
                fromfile="cm_track_architect@v1.0.0",
                tofile="cm_track_architect@v1.0.1",
                lineterm="",
            )
        )
        v1_id = f"ver_r1_{uuid.uuid4().hex[:6]}"
        v2_id = f"ver_r2_{uuid.uuid4().hex[:6]}"
        conn.execute(
            "INSERT INTO character_versions VALUES (?, 'cm_track_architect', 1, 'v1.0.0', '', '@general-sim', ?, ?, '', 0, ?);",
            (v1_id, canonical_char_sha256(v1_snap), json.dumps(v1_snap, sort_keys=True), now),
        )
        conn.execute(
            "INSERT INTO character_versions VALUES (?, 'cm_track_architect', 2, 'v1.0.1', ?, '@dark', ?, ?, ?, 1, ?);",
            (v2_id, v1_id, canonical_char_sha256(v2_snap), json.dumps(v2_snap, sort_keys=True), diff_txt, now),
        )

        entries = [
            ("j1", "cm_track_architect", v2_id, "v1.0.1", "@dark", "priming_tuning", "Lanczos POT Mipmap-Priming optimiert", "Compact-4B Skill auf 1747 Zeichen verdichtet."),
            ("j2", "cm_track_architect", v2_id, "v1.0.1", "@general-sim", "verification_note", "General-SIM Pruefung bestanden", "Token-Lint 0 Warnings, Auto-Revert + Magazin-Swap bestaetigt."),
        ]
        for jid, cid, vid, vtag, author, etype, title, summary in entries:
            conn.execute("INSERT INTO role_work_journal VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);", (jid, cid, vid, vtag, author, etype, title, summary, now))
            conn.execute("INSERT INTO role_work_journal_fts VALUES (?, ?, ?, ?, ?, ?);", (jid, cid, author, etype, title, summary))
        conn.commit()

        hits = [
            dict(r)
            for r in conn.execute(
                """
                SELECT j.journal_id, j.author_agent, j.version_tag, j.title
                FROM role_work_journal_fts f
                JOIN role_work_journal j ON j.journal_id = f.journal_id
                WHERE role_work_journal_fts MATCH '"Magazin-Swap" OR "Lanczos"'
                ORDER BY bm25(role_work_journal_fts);
                """
            ).fetchall()
        ]
    return {"v1_id": v1_id, "v2_id": v2_id, "diff_lines": len(diff_txt.splitlines()), "fts_hits": hits}


def load_live_role_count(repo_root: Path) -> int:
    chars_dir = repo_root.parent / "assetto-corsa-content" / "ac-sandbox" / "shared" / "memories" / "characters"
    if not chars_dir.is_dir():
        return 0
    return sum(1 for fp in chars_dir.glob("*.json") if fp.name != "character_manifest.sha256.json")


def main() -> int:
    git_labor_root = Path(__file__).resolve().parents[2]
    live_roles = load_live_role_count(git_labor_root)

    # 1. Token-Portabilitaet & Pfad-Lint
    portable_sample = "{{SHARED_ROOT}}/memories/characters/cm_track_architect.json"
    bad_sample = r"C:\Users\Mike\Documents\secret.txt"
    assert not HARDCODED_PATH_RE.search(portable_sample)
    assert HARDCODED_PATH_RE.search(bad_sample)
    resolved_sandbox = resolve_tokens(portable_sample, "sandbox")
    resolved_pi = resolve_tokens(portable_sample, "strikerpi")
    assert resolved_sandbox.startswith(r"\\host.lan\Data")
    assert resolved_pi.startswith("/opt/general-sim")

    # 2. §4-Freeze-Interlock (Immutable Core & :ro vs. selektiver Werkstatt-Lock)
    locks = {"cm_track_architect": True}
    assert not check_freeze_access("dark", "sandbox", "{{SHARED_ROOT}}/agents/core/agent_core_framework.py", locks)[0]
    assert not check_freeze_access("dark", "sandbox", r"D:\Original_AC_Tracks\monza\monza.kn5", locks)[0]
    assert check_freeze_access("dark", "sandbox", r"\\host.lan\Data\agents\dark\workshop\cm_track_architect\working\playbook.md", locks)[0]
    assert not check_freeze_access("rig", "simracer", r"C:\ac-sandbox\shared\agents\dark\workshop\cm_track_architect\working\playbook.md", locks)[0]

    # 3. Magazin-Werkzeugwechsel mit LIFO finally-Revert bei Budget=12
    active = [f"tool_{i}" for i in range(12)]
    standby = ["analyze_track_kn5_mips"]
    with scoped_tool_magazine(active, standby, "analyze_track_kn5_mips", max_budget=12) as swap_state:
        assert swap_state["active_count"] == 12
        assert "analyze_track_kn5_mips" in active
    assert "tool_11" in active and "analyze_track_kn5_mips" in standby and len(active) == 12

    # 4. SQLite WAL + Schema v5 + FTS5 Demo in Temp-Verzeichnis
    with tempfile.TemporaryDirectory() as tmp:
        db_res = run_sqlite_v5_demo(Path(tmp) / "lab_leitstand.db")
    assert db_res["diff_lines"] > 0 and len(db_res["fts_hits"]) == 2

    # 5. Ephemere HMAC-SHA256 Verifizierung (ohne echte Secrets)
    demo_key = b"ephemeral-lab-demo-verification-key"
    digest = canonical_char_sha256({"b": 2, "a": 1})
    sig_a = hmac.new(demo_key, digest.encode("utf-8"), hashlib.sha256).hexdigest()
    sig_b = hmac.new(demo_key, canonical_char_sha256({"a": 1, "b": 2}).encode("utf-8"), hashlib.sha256).hexdigest()
    assert hmac.compare_digest(sig_a, sig_b)

    print(
        json.dumps(
            {
                "ok": True,
                "live_characters_detected": live_roles,
                "token_resolution": {"sandbox": resolved_sandbox, "strikerpi": resolved_pi},
                "freeze_interlock_verified": True,
                "magazine_swap_lifo_reverted": True,
                "sqlite_v5_demo": db_res,
                "hmac_canonical_verified": True,
            },
            indent=2,
            ensure_ascii=False,
        )
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
