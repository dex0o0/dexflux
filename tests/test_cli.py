import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
INSTALLER = ROOT / "install.sh"


class DexFluxCliTests(unittest.TestCase):
    def make_environment(self, home: Path) -> dict[str, str]:
        env = os.environ.copy()
        env["HOME"] = str(home)
        env["XDG_DATA_HOME"] = str(home / "xdg" / "data")
        env["XDG_STATE_HOME"] = str(home / "xdg" / "state")
        env["XDG_CONFIG_HOME"] = str(home / "xdg" / "config")
        env["XDG_CACHE_HOME"] = str(home / "xdg" / "cache")
        return env

    def run_cli(
        self, env: dict[str, str], *args: str
    ) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            ["bash", str(INSTALLER), *args],
            cwd=ROOT,
            env=env,
            text=True,
            capture_output=True,
            check=False,
        )

    def test_list_json_and_doctor_are_read_only(self):
        with tempfile.TemporaryDirectory(prefix="dexflux-cli-") as temporary:
            home = Path(temporary)
            env = self.make_environment(home)

            listing = self.run_cli(env, "list", "--json")
            self.assertEqual(listing.returncode, 0, listing.stderr)
            modules = json.loads(listing.stdout)
            self.assertEqual(modules["schema_version"], 1)
            names = {module["name"] for module in modules["modules"]}
            self.assertIn("hyprland-config", names)
            self.assertIn("rofi-config", names)

            doctor = self.run_cli(env, "doctor", "--json")
            self.assertEqual(doctor.returncode, 0, doctor.stderr)
            report = json.loads(doctor.stdout)
            self.assertEqual(report["schema_version"], 1)
            self.assertTrue(report["ok"])
            self.assertIn("modules", report)
            self.assertIn("checks", report)

            self.assertFalse((home / "xdg" / "data").exists())
            self.assertFalse((home / "xdg" / "state").exists())
            self.assertFalse((home / "xdg" / "config").exists())
            self.assertFalse((home / "xdg" / "cache").exists())

    def test_check_json_is_a_single_machine_readable_document(self):
        with tempfile.TemporaryDirectory(prefix="dexflux-check-") as temporary:
            home = Path(temporary)
            env = self.make_environment(home)
            bin_dir = home / "bin"
            bin_dir.mkdir()
            for command in ("busctl", "systemctl"):
                stub = bin_dir / command
                stub.write_text("#!/usr/bin/env sh\\nexit 0\\n", encoding="utf-8")
                stub.chmod(0o755)
            env["PATH"] = f"{bin_dir}{os.pathsep}{env['PATH']}"
            result = self.run_cli(env, "check", "sleep-manager", "--json")
            self.assertEqual(result.returncode, 0, result.stderr)
            report = json.loads(result.stdout)
            self.assertEqual(report["schema_version"], 1)
            self.assertTrue(report["ok"])
            self.assertEqual(report["action"], "check")
            self.assertEqual(report["module"], "sleep-manager")

    def test_uninstall_dry_run_does_not_create_state_directories(self):
        with tempfile.TemporaryDirectory(prefix="dexflux-dry-uninstall-") as temporary:
            home = Path(temporary)
            env = self.make_environment(home)
            module_path = Path(env["XDG_DATA_HOME"]) / "dexflux" / "modules" / "fixture"
            module_path.mkdir(parents=True)
            (module_path / "local.txt").write_text("keep me\n", encoding="utf-8")

            result = self.run_cli(
                env, "uninstall", "--module", "fixture", "--force", "--dry-run"
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertTrue(module_path.is_dir())
            self.assertFalse(Path(env["XDG_STATE_HOME"]).exists())

    def test_relative_xdg_values_fall_back_to_spec_defaults(self):
        with tempfile.TemporaryDirectory(prefix="dexflux-xdg-") as temporary:
            home = Path(temporary)
            env = self.make_environment(home)
            env["XDG_DATA_HOME"] = "relative-data"
            env["XDG_STATE_HOME"] = "relative-state"

            doctor = self.run_cli(env, "doctor", "--json")
            self.assertEqual(doctor.returncode, 0, doctor.stderr)
            report = json.loads(doctor.stdout)
            self.assertTrue(report["ok"])
            data_check = next(
                item for item in report["checks"] if item["name"] == "XDG_data"
            )
            self.assertEqual(data_check["path"], str(home / ".local" / "share"))

    def test_user_config_is_validated_and_reported(self):
        with tempfile.TemporaryDirectory(prefix="dexflux-config-") as temporary:
            home = Path(temporary)
            env = self.make_environment(home)
            config_dir = Path(env["XDG_CONFIG_HOME"]) / "dexflux"
            config_dir.mkdir(parents=True)
            config_file = config_dir / "config"

            config_file.write_text("# DexFlux user settings\ncolor=never\n")
            good = self.run_cli(env, "doctor", "--json")
            self.assertEqual(good.returncode, 0, good.stderr)
            self.assertTrue(json.loads(good.stdout)["ok"])

            config_file.write_text("unknown_option=yes\n")
            bad = self.run_cli(env, "doctor", "--json")
            self.assertNotEqual(bad.returncode, 0)
            report = json.loads(bad.stdout)
            self.assertFalse(report["ok"])
            config_check = next(
                item for item in report["checks"] if item["name"] == "user_config"
            )
            self.assertFalse(config_check["ok"])

    def test_modified_module_requires_force_to_uninstall_and_can_be_restored(self):
        if os.geteuid() == 0:
            self.skipTest("installer mutation test requires an unprivileged user")

        with tempfile.TemporaryDirectory(prefix="dexflux-uninstall-") as temporary:
            home = Path(temporary)
            env = self.make_environment(home)
            module_path = (
                Path(env["XDG_DATA_HOME"]) / "dexflux" / "modules" / "personal-scripts"
            )
            edited_file = module_path / "UserScripts" / "notes-ai"

            install = self.run_cli(env, "install", "--module", "personal-scripts")
            self.assertEqual(install.returncode, 0, install.stderr)
            self.assertTrue(edited_file.is_file())

            edited_file.write_text(edited_file.read_text() + "\n# local change\n")
            refused = self.run_cli(env, "uninstall", "--module", "personal-scripts")
            self.assertNotEqual(refused.returncode, 0)
            self.assertTrue(module_path.is_dir())

            removed = self.run_cli(
                env, "uninstall", "--module", "personal-scripts", "--force"
            )
            self.assertEqual(removed.returncode, 0, removed.stderr)
            self.assertFalse(module_path.exists())

            restored = self.run_cli(env, "restore", "latest")
            self.assertEqual(restored.returncode, 0, restored.stderr)
            self.assertTrue(edited_file.is_file())
            self.assertIn("# local change", edited_file.read_text())

            doctor = self.run_cli(env, "doctor", "--json")
            self.assertEqual(doctor.returncode, 0, doctor.stderr)
            report = json.loads(doctor.stdout)
            personal = next(
                item for item in report["modules"] if item["name"] == "personal-scripts"
            )
            self.assertEqual(personal["integrity"], "clean")


if __name__ == "__main__":
    unittest.main()
