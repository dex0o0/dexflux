from __future__ import annotations

import json
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
HELPER = ROOT / "modules/wallpaper-sync/payload/wallpaper-palette.py"


class WallpaperPaletteTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = pathlib.Path(self.temp.name)
        self.home = self.root / "home"
        self.bin = self.root / "bin"
        self.wallpapers = self.home / "wallpapers"
        self.cache = self.root / "cache"
        self.bin.mkdir()
        self.wallpapers.mkdir(parents=True)
        self.cache.mkdir()
        self.one = self.wallpapers / "one.png"
        self.two = self.wallpapers / "two.png"
        self.changed = self.wallpapers / "changed.png"
        self.one.write_bytes(b"one wallpaper")
        self.two.write_bytes(b"two wallpaper")
        self.changed.write_bytes(b"changed wallpaper")
        self.log = self.root / "wallust.log"
        self.env = os.environ.copy()
        self.env.update({
            "HOME": str(self.home),
            "XDG_CACHE_HOME": str(self.cache),
            "PATH": f"{self.bin}{os.pathsep}{self.env.get('PATH', '')}",
            "MOCK_AWWW_JSON": self.provider_json(),
            "MOCK_WALLUST_LOG": str(self.log),
        })

        awww = self.bin / "awww"
        awww.write_text(
            "#!/usr/bin/env python3\n"
            "import os, sys\n"
            "if sys.argv[1:] != ['query', '-j']: raise SystemExit(2)\n"
            "print(os.environ['MOCK_AWWW_JSON'])\n",
            encoding="utf-8",
        )
        awww.chmod(0o755)

        wallust = self.bin / "wallust"
        wallust.write_text(
            "#!/usr/bin/env python3\n"
            "import json, os, pathlib, re, sys\n"
            "args = sys.argv[1:]\n"
            "wallpaper = pathlib.Path(args[args.index('run') + 1]).name\n"
            "if os.environ.get('MOCK_WALLUST_FAIL') == '1' and wallpaper == 'changed.png': raise SystemExit(9)\n"
            "config = pathlib.Path(args[args.index('--config-file') + 1]).read_text()\n"
            "target_match = re.search(r'target = (\"(?:[^\"\\\\]|\\\\.)*\")', config)\n"
            "if not target_match: raise SystemExit('missing target')\n"
            "target = pathlib.Path(json.loads(target_match.group(1)))\n"
            "colors = {'one.png': ('#112233', '#445566'), 'two.png': ('#223344', '#556677'), 'changed.png': ('#334455', '#667788')}\n"
            "primary, secondary = colors[wallpaper]\n"
            "target.write_text(json.dumps({'accentPrimary': primary, 'spectrumSecondary': secondary}))\n"
            "with open(os.environ['MOCK_WALLUST_LOG'], 'a') as stream: stream.write(wallpaper + '\\n')\n",
            encoding="utf-8",
        )
        wallust.chmod(0o755)

    def provider_json(self, first: pathlib.Path | None = None, second: pathlib.Path | None = None):
        first = first or self.one
        second = second or self.two
        return json.dumps({"": [
            {"name": "eDP-1", "width": 1920, "height": 1080, "scale": 1,
             "displaying": {"image": str(first)}},
            {"name": "HDMI-A-1", "width": 1920, "height": 1080, "scale": 1,
             "displaying": {"image": str(second)}},
        ]})

    def run_helper(self, expected=0):
        result = subprocess.run(
            [sys.executable, str(HELPER), "--refresh"],
            env=self.env,
            text=True,
            capture_output=True,
        )
        self.assertEqual(result.returncode, expected, result.stderr)
        return result

    def palette(self, monitor: str):
        return json.loads((self.cache / "dexflux/wallpaper-palettes" / f"{monitor}.json").read_text())

    def test_generates_independent_palettes_and_caches_unchanged_wallpapers(self):
        self.run_helper()
        first = self.palette("eDP-1")
        second = self.palette("HDMI-A-1")
        self.assertEqual(first["accentPrimary"], "#112233")
        self.assertEqual(second["accentPrimary"], "#223344")
        self.assertEqual(first["monitor"], "eDP-1")
        self.assertEqual(second["monitor"], "HDMI-A-1")
        self.assertEqual(self.log.read_text().splitlines(), ["one.png", "two.png"])

        self.run_helper()
        self.assertEqual(self.log.read_text().splitlines(), ["one.png", "two.png"])

        self.env["MOCK_AWWW_JSON"] = self.provider_json(self.changed, self.two)
        self.run_helper()
        self.assertEqual(self.palette("eDP-1")["accentPrimary"], "#334455")
        self.assertEqual(self.log.read_text().splitlines(), ["one.png", "two.png", "changed.png"])

    def test_missing_wallpaper_removes_stale_palette(self):
        self.run_helper()
        document = json.loads(self.env["MOCK_AWWW_JSON"])
        document[""][0]["displaying"] = {}
        self.env["MOCK_AWWW_JSON"] = json.dumps(document)
        self.run_helper()
        self.assertFalse((self.cache / "dexflux/wallpaper-palettes/eDP-1.json").exists())
        self.assertTrue((self.cache / "dexflux/wallpaper-palettes/HDMI-A-1.json").exists())

    def test_wallust_failure_clears_only_the_failed_monitor_palette(self):
        self.run_helper()
        self.env["MOCK_AWWW_JSON"] = self.provider_json(self.changed, self.two)
        self.env["MOCK_WALLUST_FAIL"] = "1"
        self.run_helper(expected=1)
        self.assertFalse((self.cache / "dexflux/wallpaper-palettes/eDP-1.json").exists())
        self.assertTrue((self.cache / "dexflux/wallpaper-palettes/HDMI-A-1.json").exists())


if __name__ == "__main__":
    unittest.main()
