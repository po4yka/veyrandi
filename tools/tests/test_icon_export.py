"""Public icon export behavior with real PNGs and the macOS decoder."""
import hashlib
import json
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import unittest
import zlib
from concurrent.futures import ThreadPoolExecutor

ROOT = Path(__file__).resolve().parents[2]
CLI = ROOT / ".agents/skills/ios-app-icons/scripts/export_icon.py"


def png(width=1024, height=1024):
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    # Opaque white art beside fully transparent pixels: never chroma-key white.
    row = b"\xff\xff\xff\xff" * (width // 2) + b"\x00\x00\x00\x00" * (width - width // 2)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress((b"\x00" + row) * height)) + chunk(b"IEND", b""))


class IconExportTests(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory(prefix="veyrandi-icons-")
        self.addCleanup(scratch.cleanup)
        self.root = Path(scratch.name)
        self.source = self.root / "explicit.png"
        self.source.write_bytes(png())
        self.output = self.root / "output"

    def run_cli(self, *extra, source=True, env=None):
        command = [sys.executable, str(CLI), "--target", "illustration",
                   "--subject", "кошka 猫", "--output-dir", str(self.output)]
        if source:
            command += ["--source", str(self.source)]
        return subprocess.run(command + list(extra), capture_output=True, encoding="utf-8", env=env)

    def test_source_is_required_even_with_newer_images(self):
        (self.root / "newer.png").write_bytes(png())
        result = self.run_cli(source=False)
        self.assertNotEqual(result.returncode, 0, "Must reject absent explicit source")
        self.assertFalse(self.output.exists())

    def artifact(self, result):
        self.assertEqual(result.returncode, 0, result.stderr)
        folder = Path(result.stdout.strip())
        return folder, json.loads((folder / "manifest.json").read_text(encoding="utf-8"))

    def test_explicit_source_unicode_palette_dimensions_and_alpha(self):
        (self.root / "newer.png").write_bytes(png(32, 32))
        original = self.source.read_bytes()
        folder, manifest = self.artifact(self.run_cli("--palette", '{"Primary":"#1F6F7F"}'))
        self.assertIn("кошka-猫", str(folder))
        self.assertEqual(manifest["subject"], "кошka 猫")
        self.assertEqual(manifest["style"], "linepop")
        self.assertEqual(manifest["palette_requested"], {"Primary": "#1F6F7F"})
        self.assertEqual(manifest["source"]["sha256"], hashlib.sha256(original).hexdigest())
        self.assertEqual((folder / "source.png").read_bytes(), original)
        self.assertEqual(self.source.read_bytes(), original)
        self.assertEqual([p["width"] for p in manifest["outputs"]], [1024, 180, 60, 32])
        for item in manifest["outputs"]:
            data = (folder / item["file"]).read_bytes()
            self.assertEqual(struct.unpack_from(">II", data, 16), (item["width"], item["height"]))
            self.assertEqual(item["sha256"], hashlib.sha256(data).hexdigest())
            self.assertTrue(item["has_alpha"])
        # Real system decode verifies opaque white and zero-alpha regions survive.
        probe = self.root / "probe.bmp"
        subprocess.run(["sips", "-s", "format", "bmp", str(folder / "preview-32.png"), "--out", str(probe)],
                       check=True, capture_output=True)
        bitmap = probe.read_bytes()
        pixels = struct.unpack_from("<I", bitmap, 10)[0]
        self.assertEqual(struct.unpack_from("<H", bitmap, 28)[0], 32)
        self.assertEqual(bitmap[pixels:pixels + 4], b"\xff\xff\xff\xff")
        self.assertEqual(bitmap[pixels + 31 * 4 + 3], 0)

    def test_unicode_subject_exports_under_an_ascii_locale(self):
        env = dict(os.environ, LC_ALL="C", LANG="C", PYTHONUTF8="0", PYTHONCOERCECLOCALE="0",
                   PYTHONIOENCODING="ascii")
        folder, manifest = self.artifact(self.run_cli(env=env))
        self.assertIn("кошka-猫", str(folder))
        self.assertEqual(manifest["subject"], "кошka 猫")

    def test_concurrent_exports_preserve_existing_files_and_treat_text_as_data(self):
        self.output.mkdir()
        existing = self.output / "keep.png"
        existing.write_bytes(b"existing")
        subject = '猫 "quoted" $(touch BAD) `touch BAD` / ../'
        with ThreadPoolExecutor(max_workers=2) as pool:
            results = list(pool.map(lambda _: self.run_cli("--subject", subject), range(2)))
        artifacts = [self.artifact(result) for result in results]
        self.assertNotEqual(artifacts[0][0], artifacts[1][0])
        for folder, manifest in artifacts:
            self.assertEqual(manifest["subject"], subject)
            self.assertTrue(folder.is_relative_to(self.output.resolve()))
        self.assertEqual(existing.read_bytes(), b"existing")
        self.assertFalse((ROOT / "BAD").exists())

    def test_invalid_inputs_publish_nothing(self):
        for data in (b"not png", png()[:-5], png(16, 32), png()[:50] + b"bad" + png()[53:]):
            with self.subTest(data=data[:24]):
                self.source.write_bytes(data)
                result = self.run_cli()
                self.assertNotEqual(result.returncode, 0)
                self.assertFalse(self.output.exists() and list(self.output.iterdir()))
        self.source.unlink()
        self.assertNotEqual(self.run_cli().returncode, 0)

    def test_missing_decoder_and_failed_conversion_publish_nothing(self):
        env = dict(os.environ, PATH=str(self.root))
        result = self.run_cli(env=env)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("sips is required", result.stderr)
        # Fault injection at the external process boundary; no success is simulated.
        fake = self.root / "sips"
        fake.write_text('#!/bin/sh\nif [ "$1" = "-g" ]; then exec /usr/bin/sips "$@"; fi\nexit 9\n')
        fake.chmod(0o755)
        result = self.run_cli(env=env)
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(list(self.output.iterdir()))

    def test_undersized_source_fails_instead_of_upscaling(self):
        self.source.write_bytes(png(1023, 1023))
        for target in ("illustration", "app-icon"):
            with self.subTest(target=target):
                result = self.run_cli("--target", target, "--style", "nimble")
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("at least 1024", result.stderr)
                self.assertFalse(self.output.exists() and list(self.output.iterdir()))

    def test_app_icon_requires_explicit_style_without_creating_output(self):
        original = self.source.read_bytes()
        result = self.run_cli("--target", "app-icon")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("--style is required for app-icon", result.stderr)
        self.assertFalse(self.output.exists())
        self.assertEqual(self.source.read_bytes(), original)

    def test_app_icon_preserves_selected_style_and_symbol_only_subject(self):
        _, manifest = self.artifact(self.run_cli("--target", "app-icon", "--style", "pulse",
                                               "--subject", "✨"))
        self.assertEqual(manifest["style"], "pulse")
        self.assertEqual(manifest["target"], "app-icon")
        self.assertEqual(manifest["subject"], "✨")

    def test_custom_app_icon_style_is_not_replaced_by_a_catalog_profile(self):
        _, manifest = self.artifact(self.run_cli("--target", "app-icon", "--style", "custom",
                                               "--subject", "A crisp pixel emblem"))
        self.assertEqual(manifest["style"], "custom")
        self.assertEqual(manifest["subject"], "A crisp pixel emblem")

    def test_unknown_style_invalid_palette_and_blank_subject_fail(self):
        for args in (("--style", "../escape"), ("--palette", "[]"),
                     ("--palette", '{"a":null}'), ("--palette", "bad"), ("--subject", " ")):
            with self.subTest(args=args):
                self.assertNotEqual(self.run_cli(*args).returncode, 0)
                self.assertFalse(self.output.exists())

    def test_all_24_styles_accept_subject_and_palette_without_rewriting(self):
        names = "candypop cardboard ceramic charcoal clay drift flare fuzzy glass glide gloss ink jot linepop marker mist nimble pebble pulse riso sketchy watercolor yarn zing".split()
        references = CLI.parents[1] / "references/styles"
        self.assertEqual({p.stem for p in references.glob("*.md")}, set(names))
        subject = "A cat beside a layered cake on a plate"
        palette = {"Primary": "#123456", "Detail": "#654321"}
        for name in names:
            with self.subTest(style=name):
                _, manifest = self.artifact(self.run_cli("--style", name, "--subject", subject,
                                                        "--palette", json.dumps(palette)))
                self.assertEqual(manifest["style"], name)
                self.assertEqual(manifest["subject"], subject)
                self.assertEqual(manifest["palette_requested"], palette)

    def test_valid_container_with_undecodable_image_data_fails(self):
        data = bytearray(png())
        start = data.index(b"IDAT")
        length = struct.unpack_from(">I", data, start - 4)[0]
        data[start + 4:start + 4 + length] = bytes(length)
        struct.pack_into(">I", data, start + 4 + length,
                         zlib.crc32(data[start:start + 4 + length]))
        self.source.write_bytes(data)
        result = self.run_cli()
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(self.output.exists() and list(self.output.iterdir()))


if __name__ == "__main__":
    unittest.main()
