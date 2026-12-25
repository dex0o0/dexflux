import importlib.util
import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
MODULE_PATH = ROOT / "modules/waybar-updates/payload/waybar-updates.py"
SPEC = importlib.util.spec_from_file_location("dexflux_waybar_updates", MODULE_PATH)
module = importlib.util.module_from_spec(SPEC)
assert SPEC and SPEC.loader
SPEC.loader.exec_module(module)


class WaybarUpdateTests(unittest.TestCase):
    def test_relative_xdg_cache_home_falls_back_to_home_cache(self):
        with tempfile.TemporaryDirectory(prefix="dexflux-waybar-") as temporary:
            home = Path(temporary)
            with patch.dict(
                os.environ, {"HOME": str(home), "XDG_CACHE_HOME": "relative-cache"}
            ):
                self.assertEqual(module.cache_directory(), home / ".cache" / "dexflux")

    def test_exit_code_two_means_up_to_date(self):
        result = module.classify_result(2, "", "")
        self.assertEqual(result["class"], "updated")
        self.assertIn("up to date", result["tooltip"])

    def test_error_is_not_reported_as_up_to_date(self):
        result = module.classify_result(1, "", "database locked")
        self.assertEqual(result["class"], "error")
        self.assertIn("database locked", result["tooltip"])

    def test_update_list_is_bounded(self):
        packages = "\n".join(f"pkg-{index}" for index in range(25))
        result = module.classify_result(0, packages, "")
        self.assertEqual(result["class"], "updates")
        self.assertEqual(result["text"], "↓ 25")
        self.assertIn("and 5 more", result["tooltip"])

    def test_empty_success_is_up_to_date(self):
        result = module.classify_result(0, "", "")
        self.assertEqual(result["class"], "updated")


if __name__ == "__main__":
    unittest.main()
