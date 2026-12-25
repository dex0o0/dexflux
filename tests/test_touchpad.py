import importlib.util
import pathlib
import sys
import unittest

# Import the payload module without writing __pycache__ into the installer payload.
sys.dont_write_bytecode = True

SCRIPT = pathlib.Path(__file__).resolve().parents[1] / "modules/personal-scripts/payload/scripts/TouchPad.py"
SPEC = importlib.util.spec_from_file_location("dexflux_touchpad", SCRIPT)
touchpad = importlib.util.module_from_spec(SPEC)
assert SPEC and SPEC.loader
SPEC.loader.exec_module(touchpad)


class TouchpadDiscoveryTests(unittest.TestCase):
    def test_discovers_all_touchpads_without_matching_regular_mice(self):
        devices = {
            "mice": [
                {"name": "Logitech USB Receiver"},
                {"name": "ELAN Touchpad"},
                {"name": "Synaptics touchpad"},
                {"name": "USB Optical Mouse"},
            ]
        }
        self.assertEqual(
            touchpad.find_touchpads(devices),
            ["ELAN Touchpad", "Synaptics touchpad"],
        )

    def test_exact_override_selects_only_requested_device(self):
        devices = {
            "mice": [
                {"name": "ELAN Touchpad"},
                {"name": "Synaptics touchpad"},
            ]
        }
        self.assertEqual(
            touchpad.find_touchpads(devices, "Synaptics touchpad"),
            ["Synaptics touchpad"],
        )

    def test_missing_override_fails_without_guessing(self):
        with self.assertRaises(RuntimeError):
            touchpad.find_touchpads({"mice": [{"name": "ELAN Touchpad"}]}, "missing")

    def test_no_touchpad_fails_without_selecting_a_regular_mouse(self):
        with self.assertRaises(RuntimeError):
            touchpad.find_touchpads({"mice": [{"name": "USB Mouse"}]})

    def test_lua_string_escapes_quotes_and_non_ascii_bytes(self):
        encoded = touchpad.lua_string('Touch "pad"')
        self.assertEqual(encoded, '"\\084\\111\\117\\099\\104\\032\\034\\112\\097\\100\\034"')

    def test_generated_code_tracks_runtime_toggle_state(self):
        code = touchpad.build_toggle_code(["ELAN Touchpad"])
        self.assertIn("_G.dexflux_touchpads", code)
        self.assertIn("hl.device({ name = name, enabled = enabled })", code)
        self.assertIn("if was_enabled == nil then was_enabled = true end", code)


if __name__ == "__main__":
    unittest.main()
