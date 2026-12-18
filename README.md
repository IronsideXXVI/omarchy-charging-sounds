# Omarchy Charging Sounds

An Omarchy shell `service` plugin (`ironsidexxvi.charging-sounds`) that plays **Volt Intake** at a constant perceived loudness whenever AC power (MagSafe or USB-C) is plugged in.

## Features

- **Native Omarchy `service` plugin** — runs inside `omarchy-shell` via `Quickshell.Services.UPower`, with zero bar clutter, zero polling, and full persistence across Omarchy updates.
- **Synced themed screen-edge animation** — fullscreen click-through `OverlayWindow` (`mask: Region {}`) that emits layered voltage rails, an inward shockwave, and tapered horizontal light filaments from both the left and right edges of the screen in sync with Volt Intake (`1.25s`). Automatically follows your active Omarchy theme's window-outline color (`Commons.Color.accent`) and respects `omarchy toggle animations`.
- **Constant loudness (1%–100%)** — reads the MacBook Pro J604 convolver's real `ell:volume` dB curve (`-37.2 dB` to `0.0 dB`) from PipeWire and compensates the stream gain so charging always sounds like **15% gain at 50% speaker volume** (`-35.08 dB` total) whether speakers are at 5% or 100%.
- **Respects Mute & 0%** — stays completely silent when muted or set to `0%`.
- **Debounce & reload safe** — tracks power state in `PersistentProperties` so plugin reloads never re-fire, and debounces USB-C PD renegotiation spikes (1.5s).

## Install

```bash
omarchy plugin add https://github.com/IronsideXXVI/omarchy-charging-sounds.git --enable --yes
```

## Test

Trigger the live shell service over IPC:

```bash
omarchy-shell charging-sounds test        # sound + edge animation together
omarchy-shell charging-sounds testVisual  # edge animation only
omarchy-shell charging-sounds testSound   # sound only
```

Inspect calculated gain without playing audio:

```bash
python3 bin/play-charger-sound.py --dry-run
python3 bin/play-charger-sound.py --sim-table
```

Run tests & manifest validation:

```bash
python3 -m unittest discover -s tests -v
omarchy plugin validate .
```

## Regenerating the Sound

`assets/volt-intake.wav` is synthesized from scratch (pure Python stdlib, 48 kHz 16-bit stereo):

```bash
python3 tools/generate-volt-intake.py
```
