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

    def test_reviewed_theme_regressions_are_fixed(self):
        brightness = (PAYLOAD / "config-brightness.rasi").read_text()
        self.assertEqual(
            len(re.findall(r"(?m)^configuration\s*\{", brightness)),
            1,
        )
        self.assertEqual(len(re.findall(r"(?m)^window\s*\{", brightness)), 1)
        self.assertIn("width: 480px;", brightness)

        for filename in (
            "config-rofi-Beats-menu.rasi",
            "config-wallpaper-effect.rasi",
        ):
            content = (PAYLOAD / filename).read_text()
            self.assertRegex(content, r"(?m)^\s*columns:\s*\d+;")
            self.assertNotRegex(content, r"(?m)^\s*colums\s*:")

        calculator = (PAYLOAD / "config-calc.rasi").read_text()
        self.assertNotIn("backgrund-color", calculator)
        self.assertIn("configuration {", calculator)
        self.assertIn("hint-result:", calculator)
        self.assertIn('"message"', calculator)
        self.assertIn("background-color: @calc-result-bg;", calculator)

        wallpaper = (PAYLOAD / "config-wallpaper.rasi").read_text()
        self.assertEqual(wallpaper.count("horizontal-align: 0.01;"), 1)
        element_match = re.search(r"(?s)element\s*\{([^}]*)\}", wallpaper)
        self.assertIsNotNone(element_match)
        self.assertEqual(element_match.group(1).count("padding: 0px;"), 1)

    def test_personal_wallpaper_symlink_and_unrelated_css_are_not_packaged(self):
        names = {path.name for path in PAYLOAD.rglob("*")}
        self.assertNotIn(".current_wallpaper", names)
        self.assertNotIn("tamrin.css", names)


if __name__ == "__main__":
    unittest.main()
