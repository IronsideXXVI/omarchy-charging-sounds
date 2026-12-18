# Omarchy Charging Sounds

A lightweight [Omarchy](https://omarchy.org) shell `service` plugin (`ironsidexxvi.charging-sounds`) that plays **Volt Intake** — a custom-synthesized electric power-on sound effect — synced with a **theme-colored left/right screen-edge animation** whenever you plug in your laptop charger (USB-C, MagSafe, or AC).

Works out of the box on any Omarchy laptop (x86 and Apple Silicon), leaves your status bar untouched, and persists cleanly across Omarchy updates.

## Features

- **Synced themed screen-edge animation** — Fullscreen, 100% click-through (`mask: Region {}`, `WlrKeyboardFocus.None`) GPU-accelerated edge glow, razor voltage rails, inward shockwave, and tapered horizontal light filaments synced to the 1.25s sound. Automatically matches your active Omarchy theme's window-outline color (`Commons.Color.accent`) live and respects `omarchy toggle animations`.
- **Custom 90s-hacker / cyberdeck sound (`Volt Intake`)** — Synthesized from scratch in pure Python (48 kHz 16-bit stereo): a taut rising electric inhale snapping into a crisp solid-state relay lock and warm settled hum.
- **Consistent loudness & respects Mute** — Dynamically compensates for your current PipeWire volume so charging stays at a comfortable, consistent level (including automatic `ell:volume` compensation for Apple Silicon Asahi/Aurora speaker DSP sinks) while staying completely silent when muted or at `0%`.
- **Zero polling, zero bar clutter** — Runs natively inside `omarchy-shell` on `Quickshell.Services.UPower` signals, with `PersistentProperties` reload safety and a 1.5s USB-C PD debounce.

## Install

```bash
omarchy plugin add https://github.com/IronsideXXVI/omarchy-charging-sounds.git --enable
```

## Test Immediately

You don't even have to unplug your charger to preview it:

```bash
omarchy-shell charging-sounds test        # sound + edge animation together
omarchy-shell charging-sounds testVisual  # edge animation only
omarchy-shell charging-sounds testSound   # sound only
```

## Manage

```bash
omarchy plugin update ironsidexxvi.charging-sounds
omarchy plugin disable ironsidexxvi.charging-sounds
omarchy plugin remove ironsidexxvi.charging-sounds
```

## Customize

- **Swap the sound:** Replace `assets/volt-intake.wav` with any 16-bit stereo WAV, or tweak and regenerate it via:
  ```bash
  python3 tools/generate-volt-intake.py
  ```
- **Check loudness math without playing audio:**
  ```bash
  python3 bin/play-charger-sound.py --dry-run
  python3 bin/play-charger-sound.py --sim-table
  ```
- **Adjust target loudness** (optional): Set `OMARCHY_CHARGING_SOUND_GAIN` (default `0.15`, valid range `0.01`–`1.0`).

## Development & Tests

```bash
omarchy plugin validate .
python3 -m unittest discover -s tests -v
```

## License

MIT — see [LICENSE](LICENSE).
