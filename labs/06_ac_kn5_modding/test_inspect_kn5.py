#!/usr/bin/env python3
"""Unit-Tests für inspect_kn5.py (KN5-Header, Material-Slots, Car- & Track-Checks)."""

from __future__ import annotations

import json
import struct
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import inspect_kn5  # noqa: E402


def _make_dds_bytes(width: int, height: int, fourcc: bytes = b"DXT5", mipmaps: int = 1) -> bytes:
    hdr = bytearray(128)
    hdr[0:4] = b"DDS "
    struct.pack_into("<I", hdr, 4, 124)
    flags = 0x1 | 0x2 | 0x4 | 0x1000 | (0x20000 if mipmaps > 1 else 0)
    struct.pack_into("<III", hdr, 8, flags, height, width)
    struct.pack_into("<I", hdr, 28, mipmaps)
    struct.pack_into("<I", hdr, 76, 32)
    struct.pack_into("<I", hdr, 80, 0x4)
    hdr[84:88] = fourcc
    return bytes(hdr) + b"\x00" * 32


def _make_png_bytes(width: int, height: int) -> bytes:
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + struct.pack(">I", 13) + b"IHDR" + ihdr + b"\x00" * 8


def _pack_kn5_str(text: str) -> bytes:
    raw = text.encode("utf-8")
    return struct.pack("<i", len(raw)) + raw


def _build_synthetic_kn5(
    path: Path,
    textures: list[tuple[str, bytes]],
    materials: list[tuple[str, str, list[tuple[str, int, str]]]],
    *,
    version: int = 5,
) -> None:
    chunks: list[bytes] = [b"sc6969", struct.pack("<i", version)]
    if version > 5:
        chunks.append(struct.pack("<i", 0))
    chunks.append(struct.pack("<i", len(textures)))
    for name, payload in textures:
        chunks.append(struct.pack("<i", 1))
        chunks.append(_pack_kn5_str(name))
        chunks.append(struct.pack("<i", len(payload)))
        chunks.append(payload)

    chunks.append(struct.pack("<i", len(materials)))
    for mat_name, shader, slots in materials:
        chunks.append(_pack_kn5_str(mat_name))
        chunks.append(_pack_kn5_str(shader))
        chunks.append(struct.pack("<BB", 0, 0))
        if version >= 5:
            chunks.append(struct.pack("<i", 0))
        chunks.append(struct.pack("<i", 0))  # props
        chunks.append(struct.pack("<i", len(slots)))
        for sampler, slot_idx, tex_name in slots:
            chunks.append(_pack_kn5_str(sampler))
            chunks.append(struct.pack("<i", slot_idx))
            chunks.append(_pack_kn5_str(tex_name))
    path.write_bytes(b"".join(chunks))


class TestInspectKn5(unittest.TestCase):
    def test_parses_texture_headers_and_material_slots(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            kn5 = Path(tmp) / "track.kn5"
            _build_synthetic_kn5(
                kn5,
                textures=[
                    ("terrain_d.dds", _make_dds_bytes(1024, 1024, b"DXT5", mipmaps=1)),
                    ("terrain_mask.dds", _make_dds_bytes(1024, 1024, b"DXT5", mipmaps=1)),
                    ("terrain_detail4.dds", _make_dds_bytes(768, 768, b"DXT5", mipmaps=1)),
                    ("sign.png", _make_png_bytes(512, 128)),
                ],
                materials=[
                    (
                        "grass general",
                        "ksMultilayer",
                        [
                            ("txDiffuse", 0, "terrain_d.dds"),
                            ("txMask", 1, "terrain_mask.dds"),
                            ("txDetailA", 5, "terrain_detail4.dds"),
                        ],
                    )
                ],
            )
            rep = inspect_kn5.inspect_kn5_file(kn5)
            self.assertEqual(rep.version, 5)
            self.assertEqual(rep.texture_count, 4)
            by_name = {t.name: t for t in rep.textures}
            self.assertEqual(by_name["terrain_detail4.dds"].width, 768)
            self.assertFalse(by_name["terrain_detail4.dds"].pot)
            self.assertEqual(by_name["sign.png"].container, "PNG")
            self.assertTrue(by_name["sign.png"].pot)

            mat = rep.materials[0]
            self.assertEqual(mat.shader, "ksMultilayer")
            self.assertEqual(
                mat.texture_slots,
                [
                    {"sampler": "txDiffuse", "slot": 0, "texture": "terrain_d.dds"},
                    {"sampler": "txMask", "slot": 1, "texture": "terrain_mask.dds"},
                    {"sampler": "txDetailA", "slot": 5, "texture": "terrain_detail4.dds"},
                ],
            )

    def test_check_track_directory_validates_models_ui_and_csp(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            ac_root = Path(tmp) / "assettocorsa"
            track_dir = ac_root / "content" / "tracks" / "demo_track"
            (track_dir / "ui" / "gp").mkdir(parents=True)
            (track_dir / "extension").mkdir(parents=True)
            loaded_dir = ac_root / "extension" / "config" / "tracks" / "loaded"
            loaded_dir.mkdir(parents=True)
            (loaded_dir / "demo_track.ini").write_text("[LIGHTING]\n", encoding="utf-8")

            main_kn5 = track_dir / "demo_track.kn5"
            unused_kn5 = track_dir / "backup_old.kn5"
            _build_synthetic_kn5(
                main_kn5,
                textures=[("terrain_d.dds", _make_dds_bytes(1024, 1024, b"DXT5", mipmaps=1))],
                materials=[("grass general", "ksMultilayer", [("txDiffuse", 0, "terrain_d.dds")])],
            )
            _build_synthetic_kn5(
                unused_kn5,
                textures=[("old.dds", _make_dds_bytes(512, 512, b"DXT1", mipmaps=8))],
                materials=[("old", "ksPerPixel", [("txDiffuse", 0, "old.dds")])],
            )
            (track_dir / "models_gp.ini").write_text("[MODEL_0]\nFILE=demo_track.kn5\n", encoding="utf-8")
            (track_dir / "ui" / "gp" / "ui_track.json").write_text(
                json.dumps({"name": "Demo Track", "city": "Abu Dhabi", "country": "UAE"}),
                encoding="utf-8",
            )
            with zipfile.ZipFile(track_dir / "extension" / "vr_mips_opt.zip", "w") as zf:
                zf.writestr("terrain_d.dds", _make_dds_bytes(1024, 1024, b"DXT5", mipmaps=11))
            (track_dir / "extension" / "ext_config.ini").write_text(
                "[INCLUDE: ext_config-vr-opt.ini]\nACTIVE = 1\n", encoding="utf-8"
            )
            (track_dir / "extension" / "ext_config-vr-opt.ini").write_text(
                "[SHADER_REPLACEMENT_...]\nMATERIALS = grass general\nRESOURCE_0 = txDiffuse\n"
                "RESOURCE_FILE_0 = extension/vr_mips_opt.zip::terrain_d.dds\n",
                encoding="utf-8",
            )

            res = inspect_kn5.check_track_directory(track_dir)
            self.assertTrue(res["healthy"], res)
            self.assertEqual(res["kn5_count"], 2)
            self.assertEqual(res["active_kn5_count"], 1)
            self.assertEqual(res["active_mip_candidates_total"], 1)
            self.assertEqual(res["ui_metadata"][0]["city"], "Abu Dhabi")
            self.assertIsNotNone(res["global_csp_loaded_ini"])
            self.assertEqual(res["local_extension"]["missing_zip_references"], [])


if __name__ == "__main__":
    unittest.main(verbosity=2)
