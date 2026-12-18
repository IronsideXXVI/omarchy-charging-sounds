#!/usr/bin/env python3
"""Unit and validation tests for ironsidexxvi.charging-sounds."""

from __future__ import annotations

import importlib.util
import json
import math
import shutil
import struct
import subprocess
import unittest
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def load_player_module():
    spec = importlib.util.spec_from_file_location("play_charger_sound", ROOT / "bin" / "play-charger-sound.py")
    assert spec and spec.loader
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


class TestChargingSoundsPlugin(unittest.TestCase):
    def test_manifest_contract(self) -> None:
        manifest = json.loads((ROOT / "manifest.json").read_text())
        self.assertEqual(manifest["schemaVersion"], 1)
        self.assertEqual(manifest["id"], "ironsidexxvi.charging-sounds")
        self.assertEqual(manifest["kinds"], ["service"])
        self.assertEqual(manifest["entryPoints"]["service"], "Service.qml")
        self.assertTrue((ROOT / "Service.qml").is_file())

    def test_omarchy_plugin_validate(self) -> None:
        if shutil.which("omarchy-plugin-validate") is None:
            self.skipTest("omarchy-plugin-validate not installed")
        res = subprocess.run(["omarchy-plugin-validate", str(ROOT)], capture_output=True, text=True)
        self.assertEqual(res.returncode, 0, msg=res.stdout + res.stderr)

    def test_sound_asset_integrity(self) -> None:
        wav = ROOT / "assets" / "volt-intake.wav"
        self.assertTrue(wav.is_file())
        with wave.open(str(wav), "rb") as wf:
            self.assertEqual(wf.getnchannels(), 2)
            self.assertEqual(wf.getsampwidth(), 2)
            self.assertEqual(wf.getframerate(), 48_000)
            n = wf.getnframes()
            self.assertGreater(n, 48_000)
            samples = struct.unpack(f"<{n * 2}h", wf.readframes(n))
        # Silent 10ms lead-in for PipeWire wake, clean zero tail, no clipping
        self.assertLessEqual(max(abs(x) for x in samples[:960]), 4)
        self.assertLessEqual(max(abs(x) for x in samples[-480:]), 16)
        self.assertLess(max(abs(x) for x in samples), 32000)

    def test_constant_loudness_math_asahi_convolver(self) -> None:
        mod = load_player_module()
        # Muted or 0% -> silent
        self.assertEqual(mod.compute_stream_gain(0.50, True, is_asahi_convolver=True)[0], 0.0)
        self.assertEqual(mod.compute_stream_gain(0.00, False, is_asahi_convolver=True)[0], 0.0)

        # 50% speaker volume -> exact 0.15 reference gain
        g50, db50 = mod.compute_stream_gain(0.50, False, is_asahi_convolver=True)
        self.assertAlmostEqual(g50, 0.15, places=4)
        self.assertAlmostEqual(db50, -18.60, places=2)

        # Constant total dB across 1%..100%
        for pct in (1, 5, 10, 15, 25, 50, 75, 100):
            g, sdb = mod.compute_stream_gain(pct / 100.0, False, is_asahi_convolver=True)
            total_db = sdb + 20.0 * math.log10(g)
            self.assertAlmostEqual(total_db, mod.TARGET_TOTAL_DB, places=2)
            # Peak never clips 0 dBFS (master peak is ~0.646)
            self.assertLess(g * 0.65, 0.95)

    def test_standard_sink_capped_safely(self) -> None:
        mod = load_player_module()
        g_low, _ = mod.compute_stream_gain(0.05, False, ell_db=None, is_asahi_convolver=False)
        self.assertLessEqual(g_low, 1.0)
        g_hi, _ = mod.compute_stream_gain(1.00, False, ell_db=None, is_asahi_convolver=False)
        self.assertAlmostEqual(20.0 * math.log10(g_hi), mod.TARGET_TOTAL_DB, places=2)

    def test_model_js_transitions(self) -> None:
        if shutil.which("node") is None:
            self.skipTest("node not installed")
        js = (ROOT / "Model.js").read_text().replace(".pragma library", "")
        script = js + """
const assert = require('assert');
assert.strictEqual(shouldPlayOnBatteryChange(true, false, 5000, 0, 1500), true);
assert.strictEqual(shouldPlayOnBatteryChange(false, true, 5000, 0, 1500), false);
assert.strictEqual(shouldPlayOnBatteryChange(false, false, 5000, 0, 1500), false);
assert.strictEqual(shouldPlayOnBatteryChange(true, true, 5000, 0, 1500), false);
assert.strictEqual(shouldPlayOnBatteryChange(true, false, 5500, 5000, 1500), false);
assert.strictEqual(shouldPlayOnBatteryChange(true, false, 6600, 5000, 1500), true);
assert.strictEqual(fileUrlToPath("file:///home/user/my%20plugin/a.py"), "/home/user/my plugin/a.py");

const fils = edgeFilaments();
assert.strictEqual(fils.length, 7);
// Symmetric top-to-bottom diamond taper peaking at center (0.50)
assert.strictEqual(fils[3].yFrac, 0.50);
assert.strictEqual(fils[3].reachScale, 1.0);
for (let i = 0; i < fils.length; i++) {
  const mirror = fils[fils.length - 1 - i];
  assert.ok(Math.abs((fils[i].yFrac + mirror.yFrac) - 1.0) < 1e-9);
  assert.strictEqual(fils[i].reachScale, mirror.reachScale);
}
assert.strictEqual(filamentProgress(0.0, 0.1), 0);
assert.strictEqual(filamentProgress(0.1, 0.1), 0);
assert.ok(filamentProgress(0.5, 0.1) > 0.5);
assert.strictEqual(filamentProgress(1.0, 0.22), 1.0);
"""
        res = subprocess.run(["node", "-e", script], capture_output=True, text=True)
        self.assertEqual(res.returncode, 0, msg=res.stdout + res.stderr)

    def test_edge_overlay_safety_and_theming(self) -> None:
        qml = (ROOT / "ChargeEdgeOverlay.qml").read_text()
        self.assertIn("OverlayWindow", qml)
        self.assertIn("mask: Region {}", qml)
        self.assertIn("WlrKeyboardFocus.None", qml)
        self.assertIn("Commons.Color.accent", qml)
        self.assertIn("Style.duration(", qml)
        self.assertIn('WlrLayershell.namespace: "omarchy-charging-edge"', qml)


if __name__ == "__main__":
    unittest.main()
