from __future__ import annotations

import json
import pathlib
import re
import shutil
import stat
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
MODULE = ROOT / "modules" / "quickshell"
PAYLOAD = MODULE / "payload"
QML = PAYLOAD / "quickshell"


class QuickshellTests(unittest.TestCase):
    def test_manifest_is_an_exact_allowlist(self):
        entries = {}
        for line_number, raw in enumerate((MODULE / "manifest.tsv").read_text().splitlines(), 1):
            if not raw or raw.startswith("#"):
                continue
            fields = raw.split("|")
            self.assertEqual(len(fields), 2, f"manifest line {line_number}")
            path, mode = fields
            self.assertNotIn(path, entries)
            self.assertRegex(mode, r"^0?[0-7]{3}$")
            target = PAYLOAD / path
            self.assertTrue(target.is_file(), f"missing payload: {path}")
            self.assertFalse(target.is_symlink(), f"symlink payload: {path}")
            self.assertEqual(stat.S_IMODE(target.stat().st_mode), int(mode, 8))
            entries[path] = int(mode, 8)
        actual = {
            path.relative_to(PAYLOAD).as_posix()
            for path in PAYLOAD.rglob("*")
            if path.is_file() or path.is_symlink()
        }
        self.assertEqual(actual, set(entries))
        self.assertNotIn("quickshell/qml_color.json", entries)

    def test_default_config_is_valid_and_complete(self):
        config = json.loads((QML / "config.json").read_text())
        self.assertEqual(config["apps"]["terminal"], "foot")
        self.assertEqual(config["apps"]["shell"], "zsh")
        self.assertIn("searchEnabled", config["search"])
        self.assertIn("prefix", config["search"])
        self.assertTrue((QML / "modules/spectrum/cava.conf").is_file())

    def test_local_qml_imports_resolve(self):
        for source in QML.rglob("*.qml"):
            text = source.read_text()
            for imported in re.findall(r'^\s*import\s+"(root:/[^"]+)"', text, re.M):
                self.assertTrue((QML / imported.removeprefix("root:/")).exists(),
                                f"{source}: unresolved import {imported}")

    def test_machine_specific_paths_and_missing_todo_hook_are_absent(self):
        for source in QML.rglob("*"):
            if source.is_file() and source.suffix in {".qml", ".js", ".json"}:
                text = source.read_text()
                self.assertNotIn("/home/dex", text, str(source))
                self.assertNotIn("Todo.addTask", text, str(source))

    def test_keybind_parser_is_disabled_until_configured(self):
        source = (QML / "services/HyprlandKeybinds.qml").read_text()
        self.assertIn("property bool enabled: false", source)
        self.assertIn("root.defaultKeybindConfigPath.length > 0", source)
        self.assertIn("root.userKeybindConfigPath.length > 0", source)

    def test_search_service_references_exist(self):
        search = (QML / "modules/overview/SearchWidget.qml").read_text()
        self.assertIn("Cliphist.fuzzyQuery", search)
        self.assertIn("Emojis.fuzzyQuery", search)
        self.assertTrue((QML / "services/Cliphist.qml").is_file())
        self.assertTrue((QML / "services/Emojis.qml").is_file())

    def test_quickshell_helper_scopes_ipc_and_checks_runtime_dependencies(self):
        helper = (PAYLOAD / "quickshell.sh").read_text()
        self.assertIn('exec qs --path "$LINK_PATH" ipc call "$@"', helper)
        self.assertIn('ipc) ipc_call "$@" ;;', helper)
        self.assertIn('doctor) [[ "$#" -eq 0 ]] || die "usage: quickshell.sh doctor"; doctor ;;', helper)
        self.assertIn("Qt5Compat/GraphicalEffects/qmldir", helper)
        self.assertIn('report_optional_feature "clipboard history and paste" cliphist wl-paste wl-copy', helper)
        self.assertIn('report_optional_feature "calculator" qalc', helper)

    def test_hyprland_config_targets_only_the_linked_dexflux_shell(self):
        startup = (ROOT / "modules/hyprland-config/payload/UserConfigs/startup-apps.lua").read_text()
        keybinds = (ROOT / "modules/hyprland-config/payload/UserConfigs/user-keybinds.lua").read_text()

        self.assertIn("local function startQuickshell()", startup)
        self.assertIn('hl.exec_cmd(shellQuote(quickshellLauncher) .. " launch")', startup)
        self.assertRegex(startup, r'(?m)^        hl\\.exec_cmd\\("qs"\\)
    def test_gpl_dependency_license_is_present(self):
        license_file = PAYLOAD / "licenses/GPL-3.0.txt"
        self.assertTrue(license_file.is_file())
        self.assertIn("GNU GENERAL PUBLIC LICENSE", license_file.read_text()[:300])
        self.assertIn("GPLv3", (QML / "modules/common/functions/levendist.js").read_text()[:400])

    def test_javascript_helpers_parse(self):
        node = shutil.which("node")
        if not node:
            self.skipTest("Node.js is not available")
        for source in (QML / "modules/common/functions").glob("*.js"):
            text = source.read_text().replace(".pragma library", "", 1)
            subprocess.run([node, "--check", "-"], input=text, text=True,
                           capture_output=True, check=True)

    def test_fuzzy_search_prepare_and_go_work(self):
        node = shutil.which("node")
        if not node:
            self.skipTest("Node.js is not available")
        source = (QML / "modules/common/functions/fuzzysort.js").read_text()
        source = source.replace(".pragma library", "", 1)
        runner = source + """
const options = [
  { name: prepare("Visual Studio Code"), id: "code" },
  { name: prepare("Firefox Browser"), id: "firefox" }
];
const results = go("vis cod", options, { all: true, key: "name" });
if (results.length !== 1 || results[0].obj.id !== "code") process.exit(1);
if (results[0].score <= 0 || results[0].indexes.length === 0) process.exit(2);
"""
        subprocess.run([node, "-e", runner], text=True, capture_output=True, check=True)

    def test_config_and_generated_palette_live_outside_payload(self):
        source = (QML / "modules/common/Directories.qml").read_text()
        self.assertIn("config}/dexflux/quickshell", source)
        self.assertIn("config}/quickshell/qml_color.json", source)
        self.assertIn("gen_cache}/dexflux/wallpaper-palettes", source)
        self.assertIn("gen_data}/dexflux/modules/wallpaper-sync/wallpaper-palette.py", source)
        self.assertFalse(any(p.name == "qml_color.json" for p in QML.rglob("*")))

    def test_spectrum_uses_palette_for_each_screen(self):
        source = (QML / "modules/spectrum/Spectrum.qml").read_text()
        self.assertIn("Directories.monitorPalettePath(screenPanel.monitorName)", source)
        self.assertIn("color: screenPanel.spectrumColor(index)", source)
        self.assertIn("wallpaperPaletteScriptPath", (QML / "modules/common/Directories.qml").read_text())
        self.assertNotIn("wallustColors", source)


if __name__ == "__main__":
    unittest.main()
)
        self.assertNotRegex(startup, r'(?m)^    hl\\.exec_cmd\\("qs"\\)
    def test_gpl_dependency_license_is_present(self):
        license_file = PAYLOAD / "licenses/GPL-3.0.txt"
        self.assertTrue(license_file.is_file())
        self.assertIn("GNU GENERAL PUBLIC LICENSE", license_file.read_text()[:300])
        self.assertIn("GPLv3", (QML / "modules/common/functions/levendist.js").read_text()[:400])

    def test_javascript_helpers_parse(self):
        node = shutil.which("node")
        if not node:
            self.skipTest("Node.js is not available")
        for source in (QML / "modules/common/functions").glob("*.js"):
            text = source.read_text().replace(".pragma library", "", 1)
            subprocess.run([node, "--check", "-"], input=text, text=True,
                           capture_output=True, check=True)

    def test_fuzzy_search_prepare_and_go_work(self):
        node = shutil.which("node")
        if not node:
            self.skipTest("Node.js is not available")
        source = (QML / "modules/common/functions/fuzzysort.js").read_text()
        source = source.replace(".pragma library", "", 1)
        runner = source + """
const options = [
  { name: prepare("Visual Studio Code"), id: "code" },
  { name: prepare("Firefox Browser"), id: "firefox" }
];
const results = go("vis cod", options, { all: true, key: "name" });
if (results.length !== 1 || results[0].obj.id !== "code") process.exit(1);
if (results[0].score <= 0 || results[0].indexes.length === 0) process.exit(2);
"""
        subprocess.run([node, "-e", runner], text=True, capture_output=True, check=True)

    def test_config_and_generated_palette_live_outside_payload(self):
        source = (QML / "modules/common/Directories.qml").read_text()
        self.assertIn("config}/dexflux/quickshell", source)
        self.assertIn("config}/quickshell/qml_color.json", source)
        self.assertIn("gen_cache}/dexflux/wallpaper-palettes", source)
        self.assertIn("gen_data}/dexflux/modules/wallpaper-sync/wallpaper-palette.py", source)
        self.assertFalse(any(p.name == "qml_color.json" for p in QML.rglob("*")))

    def test_spectrum_uses_palette_for_each_screen(self):
        source = (QML / "modules/spectrum/Spectrum.qml").read_text()
        self.assertIn("Directories.monitorPalettePath(screenPanel.monitorName)", source)
        self.assertIn("color: screenPanel.spectrumColor(index)", source)
        self.assertIn("wallpaperPaletteScriptPath", (QML / "modules/common/Directories.qml").read_text())
        self.assertNotIn("wallustColors", source)


if __name__ == "__main__":
    unittest.main()
)

        self.assertIn("if quickshellIsConfigured() then", keybinds)
        self.assertIn('shellQuote(quickshellLauncher) .. " ipc "', keybinds)
        self.assertIn('quickshellIpc .. "overview toggle"', keybinds)
        self.assertIn('quickshellIpc .. "spectrum toggle"', keybinds)
        self.assertNotIn("qs ipc call", keybinds)

    def test_gpl_dependency_license_is_present(self):
        license_file = PAYLOAD / "licenses/GPL-3.0.txt"
        self.assertTrue(license_file.is_file())
        self.assertIn("GNU GENERAL PUBLIC LICENSE", license_file.read_text()[:300])
        self.assertIn("GPLv3", (QML / "modules/common/functions/levendist.js").read_text()[:400])

    def test_javascript_helpers_parse(self):
        node = shutil.which("node")
        if not node:
            self.skipTest("Node.js is not available")
        for source in (QML / "modules/common/functions").glob("*.js"):
            text = source.read_text().replace(".pragma library", "", 1)
            subprocess.run([node, "--check", "-"], input=text, text=True,
                           capture_output=True, check=True)

    def test_fuzzy_search_prepare_and_go_work(self):
        node = shutil.which("node")
        if not node:
            self.skipTest("Node.js is not available")
        source = (QML / "modules/common/functions/fuzzysort.js").read_text()
        source = source.replace(".pragma library", "", 1)
        runner = source + """
const options = [
  { name: prepare("Visual Studio Code"), id: "code" },
  { name: prepare("Firefox Browser"), id: "firefox" }
];
const results = go("vis cod", options, { all: true, key: "name" });
if (results.length !== 1 || results[0].obj.id !== "code") process.exit(1);
if (results[0].score <= 0 || results[0].indexes.length === 0) process.exit(2);
"""
        subprocess.run([node, "-e", runner], text=True, capture_output=True, check=True)

    def test_config_and_generated_palette_live_outside_payload(self):
        source = (QML / "modules/common/Directories.qml").read_text()
        self.assertIn("config}/dexflux/quickshell", source)
        self.assertIn("config}/quickshell/qml_color.json", source)
        self.assertIn("gen_cache}/dexflux/wallpaper-palettes", source)
        self.assertIn("gen_data}/dexflux/modules/wallpaper-sync/wallpaper-palette.py", source)
        self.assertFalse(any(p.name == "qml_color.json" for p in QML.rglob("*")))

    def test_spectrum_uses_palette_for_each_screen(self):
        source = (QML / "modules/spectrum/Spectrum.qml").read_text()
        self.assertIn("Directories.monitorPalettePath(screenPanel.monitorName)", source)
        self.assertIn("color: screenPanel.spectrumColor(index)", source)
        self.assertIn("wallpaperPaletteScriptPath", (QML / "modules/common/Directories.qml").read_text())
        self.assertNotIn("wallustColors", source)


if __name__ == "__main__":
    unittest.main()
