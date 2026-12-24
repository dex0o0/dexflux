import importlib.util
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
MODULE_PATH = ROOT / "modules/waybar-updates/payload/waybar-updates.py"
SPEC = importlib.util.spec_from_file_location("dexflux_waybar_updates", MODULE_PATH)
module = importlib.util.module_from_spec(SPEC)
assert SPEC and SPEC.loader
SPEC.loader.exec_module(module)


class WaybarUpdateTests(unittest.TestCase):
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
