#!/usr/bin/env python3
"""
Play the Omarchy charger sound at a constant perceived loudness regardless of
system volume, while staying completely silent when muted or at 0%.

Works on any Omarchy Linux system with PipeWire + WirePlumber:
  - Standard PipeWire sinks (x86 laptops, headphones, Bluetooth, USB DACs):
    Compensates the standard cubic PipeWire volume curve (S^3) and caps stream
    gain <= 1.0 so hardware DACs never clip.
  - Apple Silicon Asahi/Aurora speaker convolver sinks (`*-convolver`):
    Reads the live LSP loudness compensator `ell:volume` dB value directly from
    PipeWire (`pw-dump`), keeping loudness identical from 1% to 100%.

Default calibration:
  Reference = volt-intake.wav at 15% (-16.478 dB) while speakers are at 50%
              (-18.60 dB on Apple Silicon convolver -> -35.08 dB total).
  Override reference gain with `OMARCHY_CHARGING_SOUND_GAIN` (e.g. `0.25`).
"""

from __future__ import annotations

import argparse
import array
import json
import math
import os
import re
import shutil
import subprocess
import sys
import wave
from pathlib import Path

REF_SINK_DB_AT_50 = -18.60
DEFAULT_REF_FILE_GAIN = 0.15
ASAHI_FALLBACK_MIN_DB = -37.2
DEFAULT_SOUND = Path(__file__).resolve().parent.parent / "assets" / "volt-intake.wav"


def target_total_db() -> float:
    raw = os.environ.get("OMARCHY_CHARGING_SOUND_GAIN", "").strip()
    gain = DEFAULT_REF_FILE_GAIN
    if raw:
        try:
            parsed = float(raw)
            if 0.01 <= parsed <= 1.0:
                gain = parsed
        except ValueError:
            pass
    return REF_SINK_DB_AT_50 + 20.0 * math.log10(gain)


TARGET_TOTAL_DB = REF_SINK_DB_AT_50 + 20.0 * math.log10(DEFAULT_REF_FILE_GAIN)  # -35.078 dB


def get_sink_info() -> dict:
    """Return volume (0..1), muted, node_name, and optional ell_db for default sink."""
    vol_res = subprocess.run(
        ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"],
        capture_output=True,
        text=True,
        check=True,
    )
    out = vol_res.stdout.strip()
    muted = "[MUTED]" in out
    m = re.search(r"Volume:\s*([0-9]+(?:\.[0-9]+)?)", out)
    vol = float(m.group(1)) if m else 0.0

    node_name = ""
    ell_db: float | None = None
    try:
        insp = subprocess.run(
            ["wpctl", "inspect", "@DEFAULT_AUDIO_SINK@"],
            capture_output=True,
            text=True,
            timeout=1.5,
        )
        m_name = re.search(r'node\.name\s*=\s*"([^"]+)"', insp.stdout)
        if m_name:
            node_name = m_name.group(1)
        m_id = re.search(r"^id\s+(\d+),", insp.stdout)
        if m_id and "convolver" in node_name:
            dump = subprocess.run(
                ["pw-dump", m_id.group(1)],
                capture_output=True,
                text=True,
                timeout=1.5,
            )
            objs = json.loads(dump.stdout)
            for prop in objs[0].get("info", {}).get("params", {}).get("Props", []):
                params = prop.get("params", [])
                for k in range(0, len(params) - 1, 2):
                    if params[k] == "ell:volume":
                        ell_db = float(params[k + 1])
                        break
    except Exception:
        pass

    return {
        "vol": vol,
        "muted": muted,
        "node_name": node_name,
        "ell_db": ell_db,
    }


def compute_stream_gain(
    vol: float,
    muted: bool,
    *,
    ell_db: float | None = None,
    is_asahi_convolver: bool = False,
    target_db: float | None = None,
) -> tuple[float, float]:
    """Return (linear_stream_gain, effective_sink_db)."""
    if muted or vol <= 0.0005:
        return 0.0, float("-inf")

    t_db = target_total_db() if target_db is None else target_db

    if ell_db is not None:
        sink_db = ell_db
        stream_db = t_db - sink_db
        gain = 10.0 ** (stream_db / 20.0)
        # Safety ceiling: keep peak cleanly below 0 dBFS
        return min(gain, 1.42), sink_db

    if is_asahi_convolver:
        sink_db = ASAHI_FALLBACK_MIN_DB * (1.0 - max(0.0, min(1.0, vol)))
        stream_db = t_db - sink_db
        gain = 10.0 ** (stream_db / 20.0)
        return min(gain, 1.42), sink_db

    # Standard PipeWire sink (x86 laptops, headphones, Bluetooth, USB DACs):
    # Cubic volume S^3 -> linear gain S^3. Cap stream gain <= 1.0 to avoid DAC clipping.
    sink_lin = max(vol ** 3, 1e-6)
    sink_db = 20.0 * math.log10(sink_lin)
    target_lin = 10.0 ** (t_db / 20.0)
    gain = min(target_lin / sink_lin, 1.0)
    return gain, sink_db


def play_sound(sound_path: Path, dry_run: bool = False) -> int:
    if not shutil.which("wpctl") or not shutil.which("pw-play"):
        return 0

    try:
        info = get_sink_info()
    except Exception:
        return 0

    vol = info["vol"]
    muted = info["muted"]
    is_convolver = "convolver" in info["node_name"]

    if muted or vol <= 0.0005:
        if dry_run:
            print(f"silent (sink={vol*100:.0f}%, muted={muted}, node={info['node_name']})")
        return 0

    gain, sink_db = compute_stream_gain(
        vol, muted, ell_db=info["ell_db"], is_asahi_convolver=is_convolver
    )

    if dry_run:
        stream_db = 20.0 * math.log10(max(gain, 1e-9))
        print(
            f"node={info['node_name']}  slider={vol*100:5.1f}%  "
            f"sink_db={sink_db:6.2f} dB  stream_db={stream_db:+6.2f} dB (gain={gain:.4f}x)  "
            f"total={sink_db + stream_db:6.2f} dB"
        )
        return 0

    with wave.open(str(sound_path), "rb") as wf:
        channels = wf.getnchannels()
        sampwidth = wf.getsampwidth()
        rate = wf.getframerate()
        raw = wf.readframes(wf.getnframes())

    if sampwidth != 2:
        raise ValueError(f"Expected 16-bit PCM WAV, got {sampwidth * 8}-bit")

    pcm_i16 = array.array("h")
    pcm_i16.frombytes(raw)
    if sys.byteorder != "little":
        pcm_i16.byteswap()

    scale = gain / 32768.0
    pcm_f32 = array.array("f", (s * scale for s in pcm_i16))
    if sys.byteorder != "little":
        pcm_f32.byteswap()

    proc = subprocess.run(
        [
            "pw-play",
            "--raw",
            "--format", "f32",
            "--rate", str(rate),
            "--channels", str(channels),
            "--media-role", "Notification",
            "--volume", "1.0",
            "-",
        ],
        input=pcm_f32.tobytes(),
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    return proc.returncode


def main() -> None:
    parser = argparse.ArgumentParser(description="Play charger sound at constant perceived loudness.")
    parser.add_argument("sound", nargs="?", type=Path, default=DEFAULT_SOUND)
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--sim-table", action="store_true", help="Print simulated gains across 0%%..100%%")
    args = parser.parse_args()

    if args.sim_table:
        for pct in (0, 1, 5, 10, 15, 25, 50, 75, 100):
            v = pct / 100.0
            g, sdb = compute_stream_gain(v, False, is_asahi_convolver=True)
            if g == 0.0:
                print(f"slider={pct:3d}%  -> SILENT")
            else:
                gdb = 20.0 * math.log10(g)
                print(
                    f"slider={pct:3d}%  ell={sdb:6.2f} dB  "
                    f"stream={gdb:+6.2f} dB ({g:6.4f}x)  total={sdb+gdb:6.2f} dB"
                )
        return

    sys.exit(play_sound(args.sound, dry_run=args.dry_run))


if __name__ == "__main__":
    main()
