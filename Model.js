.pragma library

// Pure helper logic for ironsidexxvi.charging-sounds so transition rules,
// file URL decoding, and edge-animation filament layouts stay unit-testable
// outside Quickshell.

function shouldPlayOnBatteryChange(wasOnBattery, isOnBattery, nowMs, lastPlayedMs, cooldownMs) {
  if (wasOnBattery !== true || isOnBattery !== false) {
    return false
  }
  if (typeof lastPlayedMs === "number" && lastPlayedMs > 0) {
    var cd = typeof cooldownMs === "number" ? cooldownMs : 1500
    if ((nowMs - lastPlayedMs) < cd) {
      return false
    }
  }
  return true
}

function fileUrlToPath(url) {
  var s = String(url || "")
  if (s.indexOf("file://") === 0) {
    s = s.slice(7)
  }
  try {
    return decodeURIComponent(s)
  } catch (e) {
    return s
  }
}

// Symmetric diamond-tapered horizontal energy filaments emitted inward from
// both left and right screen edges during the charging pulse.
// Each item specifies:
//   yFrac:       vertical position as fraction of screen height (0..1)
//   reachScale:  relative peak inward reach (longest near center)
//   thickness:   logical pixel thickness of the core light streak
//   alphaScale:  relative peak opacity
//   delayFrac:   stagger offset into rayProgress (0..0.35)
function edgeFilaments() {
  return [
    { yFrac: 0.16, reachScale: 0.44, thickness: 1.5, alphaScale: 0.58, delayFrac: 0.22 },
    { yFrac: 0.28, reachScale: 0.68, thickness: 2.0, alphaScale: 0.74, delayFrac: 0.12 },
    { yFrac: 0.39, reachScale: 0.88, thickness: 2.5, alphaScale: 0.88, delayFrac: 0.05 },
    { yFrac: 0.50, reachScale: 1.00, thickness: 3.0, alphaScale: 1.00, delayFrac: 0.00 },
    { yFrac: 0.61, reachScale: 0.88, thickness: 2.5, alphaScale: 0.88, delayFrac: 0.05 },
    { yFrac: 0.72, reachScale: 0.68, thickness: 2.0, alphaScale: 0.74, delayFrac: 0.12 },
    { yFrac: 0.84, reachScale: 0.44, thickness: 1.5, alphaScale: 0.58, delayFrac: 0.22 }
  ]
}

// Smoothly evaluate a staggered filament's progress (0..1) from global progress.
function filamentProgress(globalProgress, delayFrac) {
  var p = Number(globalProgress)
  var d = Number(delayFrac)
  if (!isFinite(p) || p <= 0) return 0
  if (!isFinite(d) || d <= 0) return Math.min(1, p)
  if (p <= d) return 0
  var denom = Math.max(0.05, 1.0 - d)
  var u = Math.min(1.0, (p - d) / denom)
  // Ease-out cubic so each streak snaps outward briskly and glides to a stop.
  return 1.0 - Math.pow(1.0 - u, 3)
}
