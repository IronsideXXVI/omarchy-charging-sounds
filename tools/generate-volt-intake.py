#!/usr/bin/env python3
"""
Standalone reproducible synthesizer for `assets/volt-intake.wav` (48 kHz, 16-bit stereo).

Volt Intake:
  1. Taut rising electrical suction inhale (300 ms)
  2. Crisp solid-state relay contact snap (+305 ms)
  3. Warm, clean low-end power hum settling down
"""

from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path
from typing import List, Tuple

SR = 48_000
TWO_PI = 2.0 * math.pi


def make_buf(dur: float) -> Tuple[List[float], List[float]]:
    n = int(round(dur * SR))
    return [0.0] * n, [0.0] * n


def pan_gains(pan: float) -> Tuple[float, float]:
    a = (max(-1.0, min(1.0, pan)) + 1.0) * 0.25 * math.pi
    return math.cos(a), math.sin(a)


def smoothstep(x: float) -> float:
    x = max(0.0, min(1.0, x))
    return x * x * (3.0 - 2.0 * x)


class Svf:
    def __init__(self) -> None:
        self.ic1 = 0.0
        self.ic2 = 0.0

    def step(self, x: float, fc: float, q: float, mode: str = "lp") -> float:
        fc = max(25.0, min(SR * 0.43, fc))
        g = math.tan(math.pi * fc / SR)
        k = 1.0 / max(0.5, q)
        a1 = 1.0 / (1.0 + g * (g + k))
        a2 = g * a1
        a3 = g * a2
        v3 = x - self.ic2
        v1 = a1 * self.ic1 + a2 * v3
        v2 = self.ic2 + a2 * self.ic1 + a3 * v3
        self.ic1 = 2.0 * v1 - self.ic1
        self.ic2 = 2.0 * v2 - self.ic2
        if mode == "lp":
            return v2
        if mode == "bp":
            return v1
        return x - k * v1 - v2


def add_click(
    l: List[float],
    r: List[float],
    start: float,
    *,
    amp: float = 0.72,
    pan: float = 0.0,
    freqs: Tuple[float, ...] = (1950.0, 3900.0, 6800.0),
    decay: float = 0.008,
    thud_hz: float = 135.0,
    thud_amp: float = 0.72,
    noise_amp: float = 0.65,
    seed: int = 61,
) -> None:
    rng = random.Random(seed)
    s0 = int(round(start * SR))
    n = min(len(l) - s0, int(round(max(decay * 6.5, 0.036) * SR)))
    if n <= 0:
        return
    gl, gr = pan_gains(pan)
    svf = Svf()
    ph = 0.0
    inv = 1.0 / SR
    for i in range(n):
        t = i * inv
        env = math.exp(-t / decay) * (i / 10.0 if i < 10 else 1.0)
        ring = sum(math.sin(TWO_PI * f * t + k * 0.7) * (0.65 ** k) for k, f in enumerate(freqs))
        ns = svf.step(rng.uniform(-1.0, 1.0) * math.exp(-t / (decay * 0.5)), freqs[0] * 1.3, 2.2, "bp")
        ph += TWO_PI * thud_hz * (0.55 + 0.85 * math.exp(-t / 0.007)) * inv
        thud = math.sin(ph) * math.exp(-t / 0.015) * thud_amp
        v = (ring * 0.32 * env + ns * noise_amp + thud) * amp
        l[s0 + i] += v * gl
        r[s0 + i] += v * gr


def add_room(
    l: List[float],
    r: List[float],
    *,
    wet: float = 0.16,
    decay: float = 0.34,
    damp_hz: float = 4400.0,
) -> Tuple[List[float], List[float]]:
    n = len(l)
    combs_l = [1091, 1327, 1583, 1847]
    combs_r = [1129, 1367, 1621, 1889]
    lp_a = (1.0 / SR) / (1.0 / (TWO_PI * damp_hz) + 1.0 / SR)

    def run(inp: List[float], dels: List[int]) -> List[float]:
        acc = [0.0] * n
        for d in dels:
            fb = decay * (0.94 ** ((d - 1080) / 550.0))
            ring = [0.0] * d
            lp = 0.0
            pos = 0
            for i in range(n):
                dl = ring[pos]
                lp += lp_a * (dl - lp)
                ring[pos] = inp[i] + lp * fb
                acc[i] += dl
                pos += 1
                if pos == d:
                    pos = 0
        for i in range(n):
            acc[i] *= 0.25
        for ap_d, ap_g in ((229, 0.48), (509, 0.42)):
            ring = [0.0] * ap_d
            pos = 0
            for i in range(n):
                x = acc[i]
                dl = ring[pos]
                v = x + dl * ap_g
                ring[pos] = v
                acc[i] = dl - v * ap_g
                pos += 1
                if pos == ap_d:
                    pos = 0
        return acc

    wl = run([0.78 * l[i] + 0.22 * r[i] for i in range(n)], combs_l)
    wr = run([0.78 * r[i] + 0.22 * l[i] for i in range(n)], combs_r)
    dry = 1.0 - wet * 0.22
    return (
        [l[i] * dry + wl[i] * wet for i in range(n)],
        [r[i] * dry + wr[i] * wet for i in range(n)],
    )


def hp(buf: List[float], hz: float) -> List[float]:
    rc = 1.0 / (TWO_PI * hz)
    a = rc / (rc + 1.0 / SR)
    out = [0.0] * len(buf)
    y = px = 0.0
    for i, x in enumerate(buf):
        y = a * (y + x - px)
        px = x
        out[i] = y
    return out


def synth_volt_intake() -> Tuple[List[float], List[float]]:
    dur = 1.25
    l, r = make_buf(dur)
    rng = random.Random(606)
    t0 = 0.025
    inv = 1.0 / SR

    # Stage 1: Rising electric suction inhale (0..300 ms)
    s0 = int(round(t0 * SR))
    in_n = int(round(0.30 * SR))
    svf_l, svf_r = Svf(), Svf()
    ph = 0.0
    for i in range(in_n):
        t = i * inv
        u = t / 0.30
        env = (u ** 1.7) * (1.0 if u < 0.96 else (1.0 - u) / 0.04)
        f_buzz = 110.0 + 330.0 * (u ** 1.6)
        ph += TWO_PI * f_buzz * inv
        buzz = math.tanh(math.sin(ph) * 2.2) * 0.32
        fc = 600.0 + 4400.0 * (u ** 1.5)
        nl = rng.uniform(-1.0, 1.0) * (1.8 if rng.random() < 0.03 else 0.7)
        nr = rng.uniform(-1.0, 1.0) * (1.8 if rng.random() < 0.03 else 0.7)
        wl = svf_l.step(nl + buzz, fc, 3.6, "bp")
        wr = svf_r.step(nr + buzz, fc * 1.06, 3.6, "bp")
        l[s0 + i] += wl * env * 0.85
        r[s0 + i] += wr * env * 0.85

    # Stage 2: Crisp relay contact snap at +305 ms
    add_click(l, r, t0 + 0.305)

    # Stage 3: Warm power-settled hum decaying smoothly from +308 ms
    h0 = int(round((t0 + 0.308) * SR))
    for i in range(len(l) - h0):
        t = i * inv
        env = smoothstep(t / 0.012) * math.exp(-t / 0.28)
        v = (
            0.55 * math.sin(TWO_PI * 110.0 * t)
            + 0.32 * math.sin(TWO_PI * 220.0 * t) * math.exp(-t / 0.22)
            + 0.16 * math.sin(TWO_PI * 330.0 * t) * math.exp(-t / 0.14)
        ) * env * 0.62
        l[h0 + i] += v
        r[h0 + i] += v

    return add_room(l, r, wet=0.16, decay=0.34, damp_hz=4400.0)


def main() -> None:
    out_path = Path(__file__).resolve().parent.parent / "assets" / "volt-intake.wav"
    out_path.parent.mkdir(parents=True, exist_ok=True)
    l, r = synth_volt_intake()
    l, r = hp(l, 42.0), hp(r, 42.0)

    n = len(l)
    fn = min(n, int(round(0.09 * SR)))
    for i in range(fn):
        idx = n - fn + i
        g = 0.5 + 0.5 * math.cos(math.pi * i / fn)
        l[idx] *= g
        r[idx] *= g

    raw_pk = max(max(abs(x) for x in l), max(abs(x) for x in r), 1e-9)
    thresh = raw_pk * 0.06
    sq = cnt = 0.0
    for i in range(n):
        if abs(l[i]) > thresh or abs(r[i]) > thresh:
            sq += l[i] * l[i] + r[i] * r[i]
            cnt += 2
    act_rms = math.sqrt(sq / max(cnt, 1.0))

    target = 10.0 ** (-16.0 / 20.0)
    ceil = 10.0 ** (-3.8 / 20.0)
    gain = target / max(act_rms, 1e-9)
    knee = ceil * 0.72
    span = ceil - knee
    for i in range(n):
        for b in (l, r):
            v = b[i] * gain
            av = abs(v)
            if av > knee:
                v = math.copysign(knee + span * math.tanh((av - knee) / span), v)
            b[i] = v

    pk = max(max(abs(x) for x in l), max(abs(x) for x in r), 1e-9)
    if pk > ceil:
        s = ceil / pk
        l = [x * s for x in l]
        r = [x * s for x in r]

    rng = random.Random(909)
    frames = bytearray(n * 4)
    pack = struct.pack_into
    for i in range(n):
        d = (rng.random() - rng.random()) / 32768.0
        pack(
            "<hh",
            frames,
            i * 4,
            int(round(max(-1.0, min(1.0, l[i] + d)) * 32767.0)),
            int(round(max(-1.0, min(1.0, r[i] + d)) * 32767.0)),
        )

    with wave.open(str(out_path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(frames)
    print(f"Wrote {out_path}")


if __name__ == "__main__":
    main()
