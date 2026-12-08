#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Synchronisiert Live-Agenten-Logs & Auswertungen aus der Pitwall in die Doku.

Erzwingt durchgängig:
- Neueste Logs immer oben (`sort_order="newest_first"`)
- Maximal 30 aktive Einträge je Agent (`per_agent_limit <= 30`)
- Aktualisiert den Bereich `<!-- PITWALL-LIVE-LOGS-START -->` ... `<!-- PITWALL-LIVE-LOGS-END -->`
  in `git-labor/Doku/05_Agents/09_pitwall-agenten-logs-und-auswertungen.md` sowie
  `assetto-corsa-content/docs/03_agenten_system/pitwall-logs-und-auswertungen.md`.
"""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import json
from pathlib import Path
import re
import sys
from typing import Any, Dict, List
from urllib.error import URLError


REPO_ROOT = Path(__file__).resolve().parents[2]
SHARED_SCRIPTS = REPO_ROOT.parent / "assetto-corsa-content" / "ac-sandbox" / "shared" / "scripts"
if SHARED_SCRIPTS.is_dir() and str(SHARED_SCRIPTS) not in sys.path:
    sys.path.insert(0, str(SHARED_SCRIPTS))

import doc_knowledge_interface as dki  # noqa: E402

MARKER_START = "<!-- PITWALL-LIVE-LOGS-START -->"
MARKER_END = "<!-- PITWALL-LIVE-LOGS-END -->"

DEFAULT_TARGETS = [
    REPO_ROOT / "Doku" / "05_Agents" / "09_pitwall-agenten-logs-und-auswertungen.md",
    REPO_ROOT.parent / "assetto-corsa-content" / "docs" / "03_agenten_system" / "pitwall-logs-und-auswertungen.md",
]


def _esc_md(text: Any, max_len: int = 110) -> str:
    clean = re.sub(r"\s+", " ", str(text or "")).strip()
    clean = clean.replace("|", "\\|").replace("<", "&lt;").replace(">", "&gt;")
    if len(clean) > max_len:
        clean = clean[: max_len - 1] + "…"
    return clean or "-"


def _fmt_ts(raw_ts: Any, fallback_local: Any = "") -> str:
    val = str(fallback_local or raw_ts or "").strip()
    if not val:
        return "-"
    ep = dki.parse_log_timestamp_epoch(val)
    if ep > 0:
        local_tz = datetime.now().astimezone().tzinfo or timezone.utc
        return datetime.fromtimestamp(ep, tz=timezone.utc).astimezone(local_tz).strftime("%Y-%m-%d %H:%M:%S")
    return val.replace("T", " ")[:19]


def render_live_markdown_block(eval_data: Dict[str, Any], per_agent_limit: int = 30) -> str:
    cap = max(1, min(dki.MAX_ACTIVE_LOGS_PER_AGENT, int(per_agent_limit)))
    kpis = eval_data.get("kpis") or {}
    db_counts = (eval_data.get("db_stats") or {}).get("counts") or {}
    coord_state = (eval_data.get("coordination") or {}).get("state") or {}
    summaries = eval_data.get("agent_summaries") or []
    recent_logs, per_ag_counts = dki.sort_and_cap_logs_per_agent(
        eval_data.get("recent_logs") or [],
        per_agent_limit=cap,
    )
    recent_proto, _ = dki.sort_and_cap_logs_per_agent(
        eval_data.get("recent_protocol") or [],
        per_agent_limit=cap,
    )

    gen_at = _fmt_ts(eval_data.get("generated_at")) or datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    light_last = ((coord_state.get("light") or {}).get("last_task_id")) or "-"
    rig_last = ((coord_state.get("rig") or {}).get("last_task_id")) or "-"

    lines: List[str] = [
        MARKER_START,
        f"*Synchronisiert aus Pitwall (`{gen_at}`) · Sortierung: **Neueste oben** · Limit: **max. {cap} aktiv / Agent***",
        "",
        "#### Live-KPIs & Datenbankstatus (`leitstand_protocol` + `leitstand.db`)",
        "",
        "| Kennzahl | Wert | Quelle / Bedeutung |",
        "| :--- | :--- | :--- |",
        f"| **Protokoll-Aufträge** | `{kpis.get('total', 0)}` | `GET /api/leitstand/protocol` |",
        f"| **VerifiedSuccess** | `{kpis.get('verified_success', 0)}` | `@light` 2-Stufen-QA bestanden |",
        f"| **Tool-/Kompetenzlücken** | `{kpis.get('gaps', 0)}` *(Archiv: `{kpis.get('archived_gaps', 0)}`)* | `capability_gaps_summary.json` |",
        f"| **Fehler / Blöcke** | `{kpis.get('errors', 0)}` | `Failed` / `VerificationFailed` / `Blocked` |",
        f"| **SQLite `leitstand.db`** | `{db_counts.get('log_entries', '-')}` Logs · `{db_counts.get('tools_catalog', '-')}` Tools · `{db_counts.get('character_profiles', '-')}` Rollen | `GET /api/leitstand/db/stats` |",
        f"| **Host-Koordination** | `Light: {_esc_md(light_last, 42)}` · `Rig: {_esc_md(rig_last, 42)}` | `GET /api/leitstand/coordination` |",
        "",
        "#### Auswertung pro Agent (max. 30 aktive Logs je Agent · neueste Aktivität oben)",
        "",
        "| Agent | Aktiv / Limit | Tasks / Logs | Erfolg | Fehler | Gaps | Quote | Aktive Rolle | Letzte Aktivität | Letzter Status |",
        "| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- | :--- | :--- |",
    ]

    if summaries:
        for row in summaries:
            ag = _esc_md(row.get("agent"), 24)
            act_cnt = min(cap, int(row.get("active_logs_count") or per_ag_counts.get(str(row.get("agent") or "").lower(), 0)))
            tl = f"{row.get('tasks_count', 0)} / {row.get('logfiles_count', 0)}"
            succ = row.get("log_success_count", 0)
            err = row.get("log_error_count", 0)
            gaps = row.get("open_gaps_count", row.get("protocol_gaps", 0))
            rate = f"{row['success_rate_pct']} %" if row.get("success_rate_pct") is not None else "-"
            role = _esc_md(row.get("active_character_id"), 32)
            ts = _fmt_ts(row.get("latest_timestamp"), row.get("latest_timestamp_local"))
            st = _esc_md(row.get("latest_status"), 28)
            lines.append(f"| **`@{ag}`** | `{act_cnt} / {cap}` | `{tl}` | `{succ}` | `{err}` | `{gaps}` | `{rate}` | `{role}` | `{ts}` | `{st}` |")
    else:
        lines.append("| *(keine Daten)* | `-` | `-` | `-` | `-` | `-` | `-` | `-` | `-` | `-` |")

    lines.extend([
        "",
        "<details>",
        f"<summary><b>Aktuelle Gesamtliste (Top {min(30, len(recent_logs))} von {len(recent_logs)} aktiven Logs · Neueste oben)</b></summary>",
        "",
        "| Zeit (lokal) | Agent | Typ / Aktion | Status | Task-ID | Vorschau |",
        "| :--- | :--- | :--- | :--- | :--- | :--- |",
    ])
    for item in recent_logs[:30]:
        ts = _fmt_ts(item.get("timestamp"), item.get("timestamp_local"))
        ag = _esc_md(item.get("agent"), 20)
        act = _esc_md(f"{item.get('kind', '-')}: {item.get('action', '-')}", 28)
        st = _esc_md(item.get("status"), 22)
        tid = _esc_md(item.get("task_id"), 34)
        prev = _esc_md(item.get("prompt") or item.get("output"), 78)
        lines.append(f"| `{ts}` | `@{ag}` | `{act}` | `{st}` | `{tid}` | {prev} |")
    lines.extend(["", "</details>", ""])

    # Pro-Agent-Details (je Agent max. 30 aktiv, neueste oben)
    grouped: Dict[str, List[Dict[str, Any]]] = {}
    for item in recent_logs:
        ag_k = str(item.get("agent") or "unknown").lower()
        grouped.setdefault(ag_k, []).append(item)

    for ag_k, items in grouped.items():
        capped_ag = items[:cap]
        lines.extend([
            "<details>",
            f"<summary><b>Agent <code>@{_esc_md(ag_k, 24)}</code> — {len(capped_ag)} / {cap} aktive Logs (neueste oben)</b></summary>",
            "",
            "| # | Zeit (lokal) | Status | Aktion | Task-ID | Inhalt / Ergebnis |",
            "| :-: | :--- | :--- | :--- | :--- | :--- |",
        ])
        for idx_i, entry in enumerate(capped_ag, start=1):
            ts = _fmt_ts(entry.get("timestamp"), entry.get("timestamp_local"))
            st = _esc_md(entry.get("status"), 22)
            act = _esc_md(entry.get("action"), 24)
            tid = _esc_md(entry.get("task_id"), 34)
            txt = _esc_md(entry.get("prompt") or entry.get("output"), 82)
            lines.append(f"| `{idx_i}` | `{ts}` | `{st}` | `{act}` | `{tid}` | {txt} |")
        lines.extend(["", "</details>", ""])

    if recent_proto:
        lines.extend([
            "<details>",
            f"<summary><b>Leitstand-Protokoll-Auswertung (Top {min(30, len(recent_proto))} · Neueste oben)</b></summary>",
            "",
            "| Zeit (lokal) | Kette | Final-Status | Fehlercode | Tool / Handler | Kurzbefund |",
            "| :--- | :--- | :--- | :--- | :--- | :--- |",
        ])
        for p in recent_proto[:30]:
            ts = _fmt_ts(p.get("timestamp"), p.get("timestamp_local"))
            chain = _esc_md(" → ".join(p.get("chain") or [str(p.get("agent") or "-")]), 34)
            fst = _esc_md(p.get("final_status"), 22)
            ec = _esc_md(p.get("error_code") or "NONE", 20)
            tool = _esc_md(p.get("tool_used") or p.get("executed_handler"), 28)
            summ = _esc_md(p.get("summary") or p.get("prompt"), 72)
            lines.append(f"| `{ts}` | `{chain}` | `{fst}` | `{ec}` | `{tool}` | {summ} |")
        lines.extend(["", "</details>", ""])

    lines.append(MARKER_END)
    return "\n".join(lines)


def update_markdown_target(target_path: Path, block: str) -> bool:
    if not target_path.is_file():
        return False
    raw = target_path.read_text(encoding="utf-8")
    pattern = re.compile(re.escape(MARKER_START) + r".*?" + re.escape(MARKER_END), re.DOTALL)
    if pattern.search(raw):
        updated = pattern.sub(lambda _: block, raw, count=1)
    else:
        updated = raw.rstrip() + "\n\n" + block + "\n"
    target_path.write_text(updated, encoding="utf-8")
    return True


def main() -> int:
    parser = argparse.ArgumentParser(description="Synchronisiert Pitwall-Logs & Auswertungen in die Doku.")
    parser.add_argument("--pitwall-url", default="http://192.168.178.86")
    parser.add_argument("--agent", default="all")
    parser.add_argument("--per-agent-limit", type=int, default=30)
    parser.add_argument("--offline-json", default="")
    parser.add_argument("--no-index-rebuild", action="store_true")
    args = parser.parse_args()

    cap = max(1, min(dki.MAX_ACTIVE_LOGS_PER_AGENT, int(args.per_agent_limit)))
    if args.offline_json:
        eval_data = json.loads(Path(args.offline_json).read_text(encoding="utf-8"))
    else:
        try:
            eval_data = dki.query_pitwall_logs(
                base_url=args.pitwall_url,
                agent=args.agent,
                per_agent_limit=cap,
                evaluations=True,
            )
        except (URLError, OSError, ValueError) as exc:
            print(json.dumps({"ok": False, "error": f"Pitwall nicht erreichbar: {exc}"}, ensure_ascii=False))
            return 1

    block = render_live_markdown_block(eval_data, per_agent_limit=cap)
    updated_files: List[str] = []
    for target in DEFAULT_TARGETS:
        if update_markdown_target(target, block):
            updated_files.append(str(target))

    rebuilt = False
    if not args.no_index_rebuild and (SHARED_SCRIPTS / "build_docs_knowledge_index.py").is_file():
        import build_docs_knowledge_index as bki  # noqa: E402
        bki.build_index()
        rebuilt = True

    print(json.dumps({
        "ok": True,
        "per_agent_limit": cap,
        "sort_order": "newest_first",
        "updated_files": updated_files,
        "per_agent_log_counts": eval_data.get("per_agent_log_counts", {}),
        "index_rebuilt": rebuilt,
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
