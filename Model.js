.pragma library

// Pure helper logic for ironsidexxvi.charging-sounds so transition rules and
// file URL decoding stay unit-testable outside Quickshell.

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
