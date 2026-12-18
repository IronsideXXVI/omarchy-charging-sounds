import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.Commons
import "Model.js" as ChargingModel

// Background Omarchy shell service plugin: plays Volt Intake at a constant
// perceived loudness AND fires a synced, theme-colored left/right screen-edge
// animation whenever AC power (MagSafe or USB-C) is plugged in.
// Uses Quickshell's native UPower signal — zero polling, zero idle wakeups,
// and survives all Omarchy system updates cleanly.
Item {
  id: root

  property var shell: null
  property var settings: ({})

  readonly property int cooldownMs: 1500
  readonly property string playerPath: ChargingModel.fileUrlToPath(Qt.resolvedUrl("bin/play-charger-sound.py"))
  readonly property string soundPath: ChargingModel.fileUrlToPath(Qt.resolvedUrl("assets/volt-intake.wav"))

  // Survives hot-reloads of the shell/plugin without losing state or re-firing.
  PersistentProperties {
    id: persisted
    reloadableId: "ironsidexxvi-charging-sounds"
    property bool initialized: false
    property bool lastOnBattery: true
    property double lastPlayedMs: 0
  }

  function triggerChargeFeedback(withSound, withVisual, styleName) {
    persisted.lastPlayedMs = Date.now()
    if (withVisual) {
      edgeOverlay.trigger(styleName || "")
    }
    if (withSound && !playProcess.running) {
      playProcess.command = ["python3", root.playerPath, root.soundPath]
      playProcess.running = true
    }
  }

  function playChargerSound() {
    triggerChargeFeedback(true, true, "")
  }

  ChargeEdgeOverlay {
    id: edgeOverlay
  }

  Process {
    id: playProcess
  }

  Connections {
    target: UPower
    function onOnBatteryChanged() {
      var nowOnBattery = UPower.onBattery
      var wasOnBattery = persisted.initialized ? persisted.lastOnBattery : nowOnBattery
      persisted.initialized = true
      persisted.lastOnBattery = nowOnBattery

      if (ChargingModel.shouldPlayOnBatteryChange(
            wasOnBattery,
            nowOnBattery,
            Date.now(),
            persisted.lastPlayedMs,
            root.cooldownMs)) {
        root.triggerChargeFeedback(true, true)
      }
    }
  }

  ShellIpc {
    target: "charging-sounds"

    function test(): void {
      root.triggerChargeFeedback(true, true, "")
    }

    function preview(style: string): void {
      root.triggerChargeFeedback(true, true, style)
    }

    function testVisual(): void {
      root.triggerChargeFeedback(false, true, "")
    }

    function testSound(): void {
      root.triggerChargeFeedback(true, false, "")
    }
  }

  Component.onCompleted: {
    if (!persisted.initialized) {
      persisted.lastOnBattery = UPower.onBattery
      persisted.initialized = true
    }
  }
}
