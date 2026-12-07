#!/usr/bin/env python3
"""
Binärer Inspektor und Integritätsprüfer für Assetto Corsa .kn5-Modelldateien.

Verwendet ausschließlich die Python-Standardbibliothek (Python 3.12+).
Inspiziert Header, Texturen, Materialien (inkl. Shader und Parameter) sowie
Fahrzeugordner auf vollständige .kn5- und UI-Dateien.
"""

from __future__ import annotations

import argparse
import configparser
import json
import struct
import sys
import zipfile
from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import BinaryIO

KN5_MAGIC = b"sc6969"
PNG_SIG = b"\x89PNG\r\n\x1a\n"
DDS_MAGIC = b"DDS "


class Kn5FormatError(ValueError):
    """Wird ausgelöst, wenn eine Datei kein gültiges KN5-Format besitzt."""


@dataclass
class TextureInfo:
    name: str
    active: bool
    size_bytes: int
    container: str | None = None
    pixel_format: str | None = None
    width: int | None = None
    height: int | None = None
    mipmaps: int | None = None
    pot: bool | None = None


@dataclass
class MaterialInfo:
    name: str
    shader: str
    blend_mode: int
    alpha_tested: bool
    depth_mode: int | None
    property_count: int
    texture_mappings: dict[str, str] = field(default_factory=dict)
    texture_slots: list[dict[str, object]] = field(default_factory=list)


@dataclass
class Kn5Inspection:
    path: str
    file_size_bytes: int
    version: int
    extra_header: int | None
    texture_count: int
    total_texture_bytes: int
    textures: list[TextureInfo]
    material_count: int
    materials: list[MaterialInfo]
    partial_parse_warning: str | None = None


def _is_power_of_two(value: int) -> bool:
    return value > 0 and (value & (value - 1)) == 0


def _parse_image_payload_header(blob: bytes) -> dict[str, object]:
    """Analysiert eingebettete PNG- oder DDS-Header verlustfrei."""
    if blob.startswith(PNG_SIG) and len(blob) >= 29:
        width, height = struct.unpack(">II", blob[16:24])
        return {
            "container": "PNG",
            "pixel_format": "PNG",
            "width": width,
            "height": height,
            "mipmaps": 1,
            "pot": _is_power_of_two(width) and _is_power_of_two(height),
        }

    if blob.startswith(DDS_MAGIC) and len(blob) >= 128:
        height, width = struct.unpack("<II", blob[12:20])
        flags = struct.unpack("<I", blob[8:12])[0]
        raw_mips = struct.unpack("<I", blob[28:32])[0]
        mipmaps = raw_mips if (flags & 0x20000 and raw_mips > 0) else max(1, raw_mips)
        pf_flags = struct.unpack("<I", blob[80:84])[0]
        fourcc = blob[84:88].decode("ascii", errors="replace").strip("\x00")
        dxgi_fmt = None
        if fourcc == "DX10" and len(blob) >= 148:
            dxgi_fmt = struct.unpack("<I", blob[128:132])[0]
        fmt = f"DX10(dxgi={dxgi_fmt})" if dxgi_fmt is not None else (fourcc or f"PF(0x{pf_flags:x})")
        return {
            "container": "DDS",
            "pixel_format": fmt,
            "width": width,
            "height": height,
            "mipmaps": mipmaps,
            "pot": _is_power_of_two(width) and _is_power_of_two(height),
        }

    return {
        "container": "OTHER",
        "pixel_format": None,
        "width": None,
        "height": None,
        "mipmaps": None,
        "pot": None,
    }


def _read_exact(stream: BinaryIO, size: int) -> bytes:
    data = stream.read(size)
    if len(data) != size:
        raise Kn5FormatError(
            f"Unerwartetes Dateiende: erwartet {size} Bytes, gelesen {len(data)} Bytes"
        )
    return data


def _read_int32(stream: BinaryIO) -> int:
    return struct.unpack("<i", _read_exact(stream, 4))[0]


def _read_uint8(stream: BinaryIO) -> int:
    return struct.unpack("<B", _read_exact(stream, 1))[0]


def _read_string(stream: BinaryIO) -> str:
    length = _read_int32(stream)
    if length < 0 or length > 10_000_000:
        raise Kn5FormatError(f"Ungültige String-Länge im KN5-Stream: {length}")
    raw = _read_exact(stream, length)
    return raw.decode("utf-8", errors="replace")


def inspect_kn5_file(file_path: Path) -> Kn5Inspection:
    """Liest Header, Texturen und Materialien einer .kn5-Datei aus."""
    if not file_path.is_file():
        raise FileNotFoundError(f"Datei nicht gefunden: {file_path}")

    file_size = file_path.stat().st_size
    if file_size < 14:
        raise Kn5FormatError(f"Datei zu klein für KN5-Header ({file_size} Bytes): {file_path}")

    textures: list[TextureInfo] = []
    materials: list[MaterialInfo] = []
    partial_warning: str | None = None
    extra_header: int | None = None
    tex_count = 0
    mat_count = 0

    with file_path.open("rb") as fh:
        magic = _read_exact(fh, 6)
        if magic != KN5_MAGIC:
            raise Kn5FormatError(
                f"Ungültige Magic-Bytes {magic!r} (erwartet {KN5_MAGIC!r}) in {file_path}"
            )

        version = _read_int32(fh)
        if version > 5:
            extra_header = _read_int32(fh)

        tex_count = _read_int32(fh)
        if tex_count < 0 or tex_count > 100_000:
            raise Kn5FormatError(f"Unplausible Texturanzahl: {tex_count}")

        for _ in range(tex_count):
            active = _read_int32(fh) != 0
            tex_name = _read_string(fh)
            tex_len = _read_int32(fh)
            if tex_len < 0:
                raise Kn5FormatError(f"Negative Texturlänge ({tex_len}) bei {tex_name}")
            head_n = min(160, tex_len)
            tex_head = _read_exact(fh, head_n) if head_n > 0 else b""
            if tex_len > head_n:
                fh.seek(tex_len - head_n, 1)
            img_meta = _parse_image_payload_header(tex_head)
            textures.append(
                TextureInfo(
                    name=tex_name,
                    active=active,
                    size_bytes=tex_len,
                    container=img_meta["container"],  # type: ignore[arg-type]
                    pixel_format=img_meta["pixel_format"],  # type: ignore[arg-type]
                    width=img_meta["width"],  # type: ignore[arg-type]
                    height=img_meta["height"],  # type: ignore[arg-type]
                    mipmaps=img_meta["mipmaps"],  # type: ignore[arg-type]
                    pot=img_meta["pot"],  # type: ignore[arg-type]
                )
            )

        try:
            mat_count = _read_int32(fh)
            if mat_count < 0 or mat_count > 100_000:
                raise Kn5FormatError(f"Unplausible Materialanzahl: {mat_count}")

            for _ in range(mat_count):
                mat_name = _read_string(fh)
                shader_name = _read_string(fh)
                blend_mode = _read_uint8(fh)
                alpha_tested = _read_uint8(fh) != 0
                depth_mode: int | None = None
                if version >= 5:
                    depth_mode = _read_int32(fh)

                prop_count = _read_int32(fh)
                if prop_count < 0 or prop_count > 10_000:
                    raise Kn5FormatError(
                        f"Unplausible Property-Anzahl ({prop_count}) bei Material {mat_name}"
                    )
                for _ in range(prop_count):
                    _ = _read_string(fh)
                    # valueA (1 float) + valueB (2 floats) + valueC (3 floats) + valueD (4 floats) = 40 Bytes
                    _ = _read_exact(fh, 40)

                tex_map_count = _read_int32(fh)
                if tex_map_count < 0 or tex_map_count > 1_000:
                    raise Kn5FormatError(
                        f"Unplausible Texture-Mapping-Anzahl ({tex_map_count}) bei Material {mat_name}"
                    )
                tex_mappings: dict[str, str] = {}
                tex_slots: list[dict[str, object]] = []
                for _ in range(tex_map_count):
                    sampler_name = _read_string(fh)
                    slot_idx = _read_int32(fh)
                    mapped_tex = _read_string(fh)
                    tex_mappings[sampler_name] = mapped_tex
                    tex_slots.append(
                        {
                            "sampler": sampler_name,
                            "slot": slot_idx,
                            "texture": mapped_tex,
                        }
                    )

                materials.append(
                    MaterialInfo(
                        name=mat_name,
                        shader=shader_name,
                        blend_mode=blend_mode,
                        alpha_tested=alpha_tested,
                        depth_mode=depth_mode,
                        property_count=prop_count,
                        texture_mappings=tex_mappings,
                        texture_slots=tex_slots,
                    )
                )
        except (Kn5FormatError, struct.error, OSError) as exc:
            partial_warning = (
                f"Material-Sektion nur teilweise geparst ({len(materials)}/{mat_count}): {exc}"
            )

    total_tex_bytes = sum(t.size_bytes for t in textures)
    return Kn5Inspection(
        path=str(file_path),
        file_size_bytes=file_size,
        version=version,
        extra_header=extra_header,
        texture_count=tex_count,
        total_texture_bytes=total_tex_bytes,
        textures=textures,
        material_count=mat_count,
        materials=materials,
        partial_parse_warning=partial_warning,
    )


def check_car_directory(car_dir: Path) -> dict:
    """Prüft einen AC-Fahrzeugordner auf KN5-Integrität, Collider und UI-Metadaten."""
    if not car_dir.is_dir():
        return {
            "car_dir": str(car_dir),
            "healthy": False,
            "errors": [f"Fahrzeugordner existiert nicht: {car_dir}"],
            "kn5_files": [],
        }

    errors: list[str] = []
    warnings: list[str] = []
    kn5_entries: list[dict] = []

    kn5_paths = sorted(car_dir.glob("*.kn5"))
    if not kn5_paths:
        errors.append("Keine einzige .kn5-Datei im Fahrzeugordner gefunden.")

    has_collider = (car_dir / "collider.kn5").is_file()
    if not has_collider:
        errors.append("Pflichtdatei collider.kn5 fehlt.")

    model_kn5 = [p for p in kn5_paths if p.name.lower() != "collider.kn5"]
    if not model_kn5:
        errors.append("Kein Fahrzeugmodell (.kn5 außer collider.kn5) vorhanden.")

    for kn5_path in kn5_paths:
        size_bytes = kn5_path.stat().st_size
        entry: dict = {
            "name": kn5_path.name,
            "size_bytes": size_bytes,
            "size_mb": round(size_bytes / (1024 * 1024), 2),
            "valid_magic": False,
            "version": None,
            "textures": None,
            "materials": None,
        }
        try:
            with kn5_path.open("rb") as fh:
                magic = fh.read(6)
                ver_bytes = fh.read(4)
                if magic == KN5_MAGIC and len(ver_bytes) == 4:
                    entry["valid_magic"] = True
                    entry["version"] = struct.unpack("<i", ver_bytes)[0]
                else:
                    errors.append(f"Ungültiger KN5-Header in {kn5_path.name}")
            if kn5_path.name.lower() != "collider.kn5" and size_bytes < 10_000:
                warnings.append(
                    f"Sehr kleine Modell-KN5 ({size_bytes} Bytes): {kn5_path.name}"
                )
        except OSError as exc:
            errors.append(f"Lesefehler bei {kn5_path.name}: {exc}")
        kn5_entries.append(entry)

    ui_car_path = car_dir / "ui" / "ui_car.json"
    ui_car_name: str | None = None
    if not ui_car_path.is_file():
        errors.append("Metadaten-Datei ui/ui_car.json fehlt.")
    else:
        try:
            ui_raw = ui_car_path.read_text(encoding="utf-8-sig", errors="replace")
            ui_json = json.loads(ui_raw)
            ui_car_name = ui_json.get("name")
        except json.JSONDecodeError as exc:
            errors.append(f"ui/ui_car.json ist ungültiges JSON: {exc}")

    ext_cfg = car_dir / "extension" / "ext_config.ini"
    return {
        "car_dir": str(car_dir),
        "car_id": car_dir.name,
        "ui_car_name": ui_car_name,
        "has_ext_config": ext_cfg.is_file(),
        "kn5_count": len(kn5_entries),
        "kn5_files": kn5_entries,
        "errors": errors,
        "warnings": warnings,
        "healthy": len(errors) == 0,
    }


def _read_models_ini(ini_path: Path) -> list[str]:
    """Liest die aktiven `FILE=`-Einträge einer AC-`models*.ini` in Reihenfolge aus."""
    parser = configparser.ConfigParser(strict=False)
    parser.read_string(ini_path.read_text(encoding="utf-8-sig", errors="replace"))
    files: list[str] = []
    for section in parser.sections():
        if section.upper().startswith("MODEL_") and parser.has_option(section, "FILE"):
            val = parser.get(section, "FILE").strip()
            if val:
                files.append(val)
    return files


def _read_track_ui_metadata(track_dir: Path) -> list[dict[str, object]]:
    """Liest `ui/ui_track.json` sowie optionale Layout-Unterordner (`ui/<layout>/ui_track.json`)."""
    ui_dir = track_dir / "ui"
    if not ui_dir.is_dir():
        return []
    candidates: list[tuple[str, Path]] = []
    root_ui = ui_dir / "ui_track.json"
    if root_ui.is_file():
        candidates.append(("default", root_ui))
    for sub in sorted(ui_dir.iterdir()):
        if sub.is_dir() and (sub / "ui_track.json").is_file():
            candidates.append((sub.name, sub / "ui_track.json"))

    results: list[dict[str, object]] = []
    for layout_name, json_path in candidates:
        try:
            data = json.loads(json_path.read_text(encoding="utf-8-sig", errors="replace"))
            results.append(
                {
                    "layout": layout_name,
                    "path": str(json_path),
                    "name": data.get("name"),
                    "city": data.get("city"),
                    "country": data.get("country"),
                    "tags": data.get("tags") or [],
                    "length": data.get("length"),
                    "pitboxes": data.get("pitboxes"),
                }
            )
        except (OSError, json.JSONDecodeError) as exc:
            results.append(
                {
                    "layout": layout_name,
                    "path": str(json_path),
                    "error": f"Ungültiges JSON: {exc}",
                }
            )
    return results


def _inspect_extension_dir(ext_dir: Path, errors: list[str]) -> dict[str, object]:
    """Prüft `extension/ext_config*.ini` und `extension/vr_mips*.zip` nicht-destruktiv."""
    ini_files = sorted(ext_dir.glob("ext_config*.ini"))
    zip_files = sorted(ext_dir.glob("vr_mips*.zip"))
    includes: list[str] = []
    resource_refs: list[str] = []
    zip_members: dict[str, set[str]] = {}
    zip_reports: list[dict[str, object]] = []

    for zp in zip_files:
        valid_pot_dds = 0
        invalid_entries: list[str] = []
        names: set[str] = set()
        try:
            with zipfile.ZipFile(zp, "r") as zf:
                for member in zf.namelist():
                    names.add(member.lower())
                    if not member.lower().endswith(".dds"):
                        continue
                    meta = _parse_image_payload_header(zf.read(member)[:160])
                    mips = int(meta["mipmaps"] or 0)
                    if meta["container"] == "DDS" and mips > 1 and bool(meta["pot"]):
                        valid_pot_dds += 1
                    else:
                        invalid_entries.append(f"{member}(mips={mips},pot={meta['pot']})")
        except (OSError, zipfile.BadZipFile) as exc:
            errors.append(f"Defektes Mip-Zip {zp.name}: {exc}")
        zip_members[zp.name.lower()] = names
        zip_reports.append(
            {
                "name": zp.name,
                "size_bytes": zp.stat().st_size,
                "valid_mipped_pot_dds": valid_pot_dds,
                "invalid_entries": invalid_entries,
            }
        )
        if invalid_entries:
            errors.append(f"Ungültige DDS-Einträge in {zp.name}: {', '.join(invalid_entries[:5])}")

    for ini_path in ini_files:
        for line in ini_path.read_text(encoding="utf-8", errors="replace").splitlines():
            stripped = line.strip()
            if stripped.upper().startswith("[INCLUDE:"):
                includes.append(stripped)
            elif stripped.lower().startswith("resource_file_"):
                resource_refs.append(stripped.split("=", 1)[1].strip())

    missing_refs: list[str] = []
    for ref in resource_refs:
        if "::" not in ref:
            continue
        left, member = ref.split("::", 1)
        zname = Path(left.strip()).name.lower()
        if zname in zip_members and member.strip().lower() not in zip_members[zname]:
            missing_refs.append(ref)
    if missing_refs:
        errors.append(f"Fehlende Zip-Referenzen in ext_config: {', '.join(missing_refs[:5])}")

    return {
        "path": str(ext_dir),
        "ext_config_files": [p.name for p in ini_files],
        "includes": includes,
        "resource_references": resource_refs,
        "missing_zip_references": missing_refs,
        "vr_mip_zips": zip_reports,
    }


def check_track_directory(track_dir: Path) -> dict:
    """Prüft einen AC-Streckenordner auf aktive Layout-KN5s, Textur-Mips, UI & CSP-Config."""
    if not track_dir.is_dir():
        return {
            "track_dir": str(track_dir),
            "healthy": False,
            "errors": [f"Streckenordner existiert nicht: {track_dir}"],
            "kn5_files": [],
        }

    errors: list[str] = []
    warnings: list[str] = []

    models_inis: dict[str, list[str]] = {}
    active_kn5_names: set[str] = set()
    for ini_path in sorted(track_dir.glob("models*.ini")):
        listed = _read_models_ini(ini_path)
        models_inis[ini_path.name] = listed
        active_kn5_names.update(Path(item).name.lower() for item in listed)
        for item in listed:
            if not (track_dir / item).is_file():
                errors.append(f"{ini_path.name} referenziert fehlende KN5-Datei: {item}")

    kn5_paths = sorted(track_dir.glob("*.kn5"))
    if not kn5_paths:
        errors.append("Keine einzige .kn5-Datei im Streckenordner gefunden.")

    kn5_reports: list[dict[str, object]] = []
    total_mip_candidates = 0
    for kn5_path in kn5_paths:
        is_active = (
            kn5_path.name.lower() in active_kn5_names
            if models_inis
            else True
        )
        try:
            insp = inspect_kn5_file(kn5_path)
            candidates = [
                {
                    "name": t.name,
                    "container": t.container,
                    "format": t.pixel_format,
                    "dims": f"{t.width}x{t.height}" if t.width and t.height else None,
                    "mipmaps": t.mipmaps,
                    "pot": t.pot,
                }
                for t in insp.textures
                if t.active
                and (t.width or 0) >= 32
                and (t.height or 0) >= 32
                and not (str(t.pixel_format or "").startswith("DX10(") and (t.mipmaps or 0) >= 4)
                and (t.container == "PNG" or (t.mipmaps or 0) <= 1 or t.pot is False)
            ]
            if is_active:
                total_mip_candidates += len(candidates)
            kn5_reports.append(
                {
                    "name": kn5_path.name,
                    "active_in_models_ini": is_active,
                    "size_bytes": insp.file_size_bytes,
                    "size_mb": round(insp.file_size_bytes / (1024 * 1024), 2),
                    "version": insp.version,
                    "textures": insp.texture_count,
                    "materials": insp.material_count,
                    "mip_candidate_count": len(candidates),
                    "mip_candidates_sample": candidates[:12],
                }
            )
            if insp.partial_parse_warning:
                warnings.append(f"{kn5_path.name}: {insp.partial_parse_warning}")
        except (Kn5FormatError, OSError) as exc:
            errors.append(f"KN5-Fehler in {kn5_path.name}: {exc}")

    ui_entries = _read_track_ui_metadata(track_dir)
    if not ui_entries:
        warnings.append("Keine ui_track.json unter ui/ gefunden.")
    for entry in ui_entries:
        if "error" in entry:
            errors.append(f"{entry['path']}: {entry['error']}")

    ext_dir = track_dir / "extension"
    ext_report = _inspect_extension_dir(ext_dir, errors) if ext_dir.is_dir() else None

    global_csp_loaded: str | None = None
    if (
        track_dir.parent.name.lower() == "tracks"
        and track_dir.parent.parent.name.lower() == "content"
    ):
        ac_root = track_dir.parent.parent.parent
        loaded_ini = ac_root / "extension" / "config" / "tracks" / "loaded" / f"{track_dir.name}.ini"
        if loaded_ini.is_file():
            global_csp_loaded = str(loaded_ini)

    return {
        "track_dir": str(track_dir),
        "track_id": track_dir.name,
        "models_inis": models_inis,
        "kn5_count": len(kn5_reports),
        "active_kn5_count": sum(1 for k in kn5_reports if k.get("active_in_models_ini")),
        "active_mip_candidates_total": total_mip_candidates,
        "kn5_files": kn5_reports,
        "ui_metadata": ui_entries,
        "local_extension": ext_report,
        "global_csp_loaded_ini": global_csp_loaded,
        "errors": errors,
        "warnings": warnings,
        "healthy": len(errors) == 0,
    }


def _format_texture_details(tex: TextureInfo) -> str:
    dims = f"{tex.width}x{tex.height}" if tex.width and tex.height else "-"
    fmt = tex.pixel_format or tex.container or "?"
    mips = f"mips={tex.mipmaps}" if tex.mipmaps is not None else "mips=?"
    pot_flag = "" if tex.pot is None else (" POT" if tex.pot else " non-POT")
    return f"{fmt} {dims} {mips}{pot_flag}"


def _print_inspection(report: Kn5Inspection, top_n: int, material_filter: str | None = None) -> None:
    tex_mb = report.total_texture_bytes / (1024 * 1024)
    file_mb = report.file_size_bytes / (1024 * 1024)
    print(f"KN5-Analyse: {report.path}")
    print(
        f"  Dateigröße : {report.file_size_bytes:,} Bytes ({file_mb:.2f} MB)"
    )
    print(
        f"  KN5-Version: {report.version}"
        + (f" (extra={report.extra_header})" if report.extra_header is not None else "")
    )
    print(f"  Texturen   : {report.texture_count} (Payload: {tex_mb:.2f} MB)")
    print(f"  Materialien: {report.material_count}")
    if report.partial_parse_warning:
        print(f"  WARNUNG    : {report.partial_parse_warning}")

    tex_by_name = {t.name.lower(): t for t in report.textures}

    if material_filter:
        q = material_filter.lower().strip()
        matched = [
            mat for mat in report.materials
            if q in mat.name.lower() or q in mat.shader.lower()
        ]
        print(f"\nMaterial-Filter '{material_filter}' ({len(matched)} Treffer):")
        for mat in matched:
            print(
                f"  * {mat.name} | shader={mat.shader} blend={mat.blend_mode} "
                f"alpha={mat.alpha_tested} props={mat.property_count}"
            )
            for slot in mat.texture_slots:
                tname = str(slot["texture"])
                tinfo = tex_by_name.get(tname.lower())
                detail = _format_texture_details(tinfo) if tinfo else "Textur nicht im Pool"
                print(
                    f"      slot[{slot['slot']}] {slot['sampler']:<14} -> {tname} ({detail})"
                )
        return

    print(f"\nTop {min(top_n, len(report.textures))} größte Texturen:")
    for tex in sorted(report.textures, key=lambda t: t.size_bytes, reverse=True)[:top_n]:
        kb = tex.size_bytes / 1024
        print(f"  - {tex.name:<40} {kb:8.1f} KB  [{_format_texture_details(tex)}] (active={tex.active})")

    shader_counts: dict[str, int] = {}
    for mat in report.materials:
        shader_counts[mat.shader] = shader_counts.get(mat.shader, 0) + 1
    if shader_counts:
        print("\nVerwendete Shader:")
        for shader, count in sorted(shader_counts.items(), key=lambda kv: (-kv[1], kv[0])):
            print(f"  - {shader:<32} {count:3d}x")

    print(f"\nErste {min(top_n, len(report.materials))} Materialien:")
    for mat in report.materials[:top_n]:
        if mat.texture_slots:
            tx = ", ".join(f"[{s['slot']}]{s['sampler']}={s['texture']}" for s in mat.texture_slots)
        else:
            tx = ", ".join(f"{k}={v}" for k, v in mat.texture_mappings.items())
        print(
            f"  - {mat.name:<28} shader={mat.shader} blend={mat.blend_mode} "
            f"alpha={mat.alpha_tested} [{tx}]"
        )


def _print_car_check(result: dict) -> None:
    status = "HEALTHY" if result["healthy"] else "DEFECT"
    print(f"Car-Check [{status}]: {result['car_id']} ({result['car_dir']})")
    if result.get("ui_car_name"):
        print(f"  UI-Name    : {result['ui_car_name']}")
    print(f"  ext_config : {'vorhanden' if result.get('has_ext_config') else 'nicht vorhanden'}")
    print(f"  KN5-Dateien: {result['kn5_count']}")
    for kf in result["kn5_files"]:
        print(
            f"    * {kf['name']:<32} {kf['size_bytes']:>11,} Bytes "
            f"({kf['size_mb']:>6.2f} MB) v={kf['version']} magic={kf['valid_magic']}"
        )
    for warn in result.get("warnings", []):
        print(f"  WARNUNG: {warn}")
    for err in result.get("errors", []):
        print(f"  FEHLER : {err}")


def _print_track_check(result: dict) -> None:
    status = "HEALTHY" if result["healthy"] else "DEFECT"
    print(f"Track-Check [{status}]: {result['track_id']} ({result['track_dir']})")
    for ui in result.get("ui_metadata", []):
        print(
            f"  UI [{ui.get('layout')}] : {ui.get('name')} | Stadt={ui.get('city')} "
            f"| Land={ui.get('country')} | Länge={ui.get('length')} | Boxen={ui.get('pitboxes')}"
        )
    for ini_name, files in result.get("models_inis", {}).items():
        print(f"  {ini_name:<12}: {', '.join(files)}")
    print(
        f"  KN5-Dateien : {result['kn5_count']} gesamt / "
        f"{result['active_kn5_count']} in models*.ini aktiv "
        f"(Mip-Kandidaten aktiv: {result['active_mip_candidates_total']})"
    )
    for kf in result.get("kn5_files", []):
        role = "AKTIV  " if kf.get("active_in_models_ini") else "INAKTIV"
        print(
            f"    * [{role}] {kf['name']:<26} {kf['size_mb']:>6.2f} MB  "
            f"Tex={kf['textures']:>3} Mat={kf['materials']:>3} MipKand={kf['mip_candidate_count']}"
        )
    ext = result.get("local_extension")
    if ext:
        print(f"  Lokal CSP   : {', '.join(ext['ext_config_files']) or '-'}")
        for inc in ext.get("includes", []):
            print(f"    Include   : {inc}")
        for zp in ext.get("vr_mip_zips", []):
            print(f"    Mip-Zip   : {zp['name']} ({zp['valid_mipped_pot_dds']} gültige POT-DDS)")
    if result.get("global_csp_loaded_ini"):
        print(f"  Global CSP  : {result['global_csp_loaded_ini']}")
    for warn in result.get("warnings", []):
        print(f"  WARNUNG: {warn}")
    for err in result.get("errors", []):
        print(f"  FEHLER : {err}")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Inspiziert Assetto Corsa .kn5-Dateien und prüft Fahrzeug-/Streckenordner auf Vollständigkeit."
    )
    target = parser.add_mutually_exclusive_group(required=True)
    target.add_argument("--file", type=Path, help="Pfad zu einer einzelnen .kn5-Datei")
    target.add_argument(
        "--check-car-dir",
        type=Path,
        help="Pfad zu einem Fahrzeugordner (z. B. .../content/cars/gp_2025_rb21)",
    )
    target.add_argument(
        "--check-track-dir",
        type=Path,
        help="Pfad zu einem Streckenordner (z. B. .../content/tracks/night_acu_yasmarina)",
    )
    parser.add_argument(
        "--material",
        type=str,
        default=None,
        help="Bei --file: Material- oder Shader-Teilstring zum Anzeigen aller Shader-Slots & Texturheader",
    )
    parser.add_argument(
        "--top",
        type=int,
        default=10,
        help="Anzahl der größten Texturen/Materialien in der Textausgabe (Standard: 10)",
    )
    parser.add_argument(
        "--json",
        action="store_true",
        help="Ergebnis als JSON auf stdout ausgeben",
    )
    args = parser.parse_args(argv)

    if args.file:
        try:
            inspection = inspect_kn5_file(args.file)
        except (FileNotFoundError, Kn5FormatError, OSError) as exc:
            if args.json:
                print(json.dumps({"healthy": False, "error": str(exc)}, indent=2))
            else:
                print(f"FEHLER: {exc}", file=sys.stderr)
            return 1

        if args.json:
            print(json.dumps(asdict(inspection), indent=2, ensure_ascii=False))
        else:
            _print_inspection(inspection, args.top, material_filter=args.material)
        return 0

    if args.check_car_dir:
        result = check_car_directory(args.check_car_dir)
        if args.json:
            print(json.dumps(result, indent=2, ensure_ascii=False))
        else:
            _print_car_check(result)
        return 0 if result["healthy"] else 1

    result = check_track_directory(args.check_track_dir)
    if args.json:
        print(json.dumps(result, indent=2, ensure_ascii=False))
    else:
        _print_track_check(result)
    return 0 if result["healthy"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
