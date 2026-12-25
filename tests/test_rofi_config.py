from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
MODULE = ROOT / "modules" / "rofi-config"
PAYLOAD = MODULE / "payload"
MANIFEST = MODULE / "manifest.tsv"


class RofiConfigModuleTests(unittest.TestCase):
    def test_manifest_is_an_exact_allowlist(self):
        entries = {}
        for line_number, raw in enumerate(MANIFEST.read_text().splitlines(), 1):
            if not raw or raw.startswith("#"):
                continue
            parts = raw.split("|")
            self.assertEqual(len(parts), 2, f"manifest line {line_number}")
            path, mode = parts
            self.assertNotIn(path, entries, f"duplicate path: {path}")
            self.assertEqual(mode, "0644", f"unexpected file mode: {path}")
            target = PAYLOAD / path
            self.assertTrue(target.is_file(), f"missing file: {path}")
            self.assertFalse(target.is_symlink(), f"symlink not allowed: {path}")
            entries[path] = mode

        actual = {
            path.relative_to(PAYLOAD).as_posix()
            for path in PAYLOAD.rglob("*")
            if path.is_file() or path.is_symlink()
        }
        self.assertEqual(actual, set(entries))
        self.assertEqual(len(entries), 24)

    def test_relative_imports_and_themes_resolve(self):
        directive = re.compile(r'^\s*@(import|theme)\s+"([^"]+)"', re.MULTILINE)
        for source in PAYLOAD.rglob("*.rasi"):
            content = source.read_text()
            self.assertNotIn("~/.config/rofi/", content, str(source))
            for kind, reference in directive.findall(content):
                target = (source.parent / reference).resolve()
                self.assertTrue(
                    target.is_file(),
                    f"{source.relative_to(PAYLOAD)}: unresolved @{kind} {reference}",
                )

    def test_main_theme_uses_the_relative_wallust_snapshot(self):
        master = (PAYLOAD / "master-config.rasi").read_text()
        self.assertIn('@theme "wallust/colors-rofi.rasi"', master)
        self.assertTrue((PAYLOAD / "wallust/colors-rofi.rasi").is_file())

    def test_personal_wallpaper_symlink_and_unrelated_css_are_not_packaged(self):
        names = {path.name for path in PAYLOAD.rglob("*")}
        self.assertNotIn(".current_wallpaper", names)
        self.assertNotIn("tamrin.css", names)


if __name__ == "__main__":
    unittest.main()
