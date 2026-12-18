pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as ChargingModel

// Fullscreen, click-through screen-edge charging animation synced to Volt Intake
// (1.25s): themed live to Omarchy's active window-outline accent color
// (`Commons.Color.accent`). Energy rails ignite from both the left and right
// screen edges during the electric inhale (0..310ms), crest with an inward
// shockwave and tapered voltage filaments on the relay snap (310..430ms), and
// dissolve smoothly with the warm settled hum (430..1260ms).
Item {
  id: root

  property bool animating: false
  property bool pendingStart: false

  // Driven by chargeSequence
  property real railHeight: 0.0
  property real auraReach: 0.0
  property real glowOpacity: 0.0
  property real flashOpacity: 0.0
  property real rayProgress: 0.0
  property real rayOpacity: 0.0
  property real shockwaveProgress: 0.0
  property real shockwaveOpacity: 0.0

  // Matches the active Omarchy theme's window-outline color live.
  readonly property color accentColor: Commons.Color.accent
  readonly property color hotColor: Util.mix(accentColor, Commons.Color.foreground, 0.42)
  readonly property var filaments: ChargingModel.edgeFilaments()

  function resetValues() {
    railHeight = 0.0
    auraReach = 0.0
    glowOpacity = 0.0
    flashOpacity = 0.0
    rayProgress = 0.0
    rayOpacity = 0.0
    shockwaveProgress = 0.0
    shockwaveOpacity = 0.0
  }

  function startSequence() {
    pendingStart = false
    revealGuardTimer.stop()
    chargeSequence.stop()
    resetValues()
    chargeSequence.start()
  }

  function trigger() {
    if (Style.duration(100) <= 0) {
      return
    }
    chargeSequence.stop()
    resetValues()
    pendingStart = true
    animating = true
    if (overlay.contentRevealed) {
      startSequence()
    } else {
      revealGuardTimer.restart()
    }
  }

  Timer {
    id: revealGuardTimer
    interval: 120
    repeat: false
    onTriggered: {
      if (root.pendingStart && root.animating) {
        root.startSequence()
      }
    }
  }

  SequentialAnimation {
    id: chargeSequence
    onFinished: {
      root.resetValues()
      root.animating = false
    }

    // Phase 1 (0..310ms): Electric inhale — rails zip from center to full edge
    // height while the feathered theme aura gathers inward.
    ParallelAnimation {
      NumberAnimation {
        target: root
        property: "railHeight"
        from: 0.08
        to: 1.0
        duration: Style.duration(310)
        easing.type: Easing.Bezier
        easing.bezierCurve: Style.easeOut
      }
      NumberAnimation {
        target: root
        property: "auraReach"
        from: 0.0
        to: 0.56
        duration: Style.duration(310)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: root
        property: "glowOpacity"
        from: 0.0
        to: 0.72
        duration: Style.duration(310)
        easing.type: Easing.OutCubic
      }
    }

    // Phase 2 (310..440ms): Relay snap crest — aura surges to full reach,
    // edge rail flashes crisp, inward shockwave & tapered filaments fire.
    ParallelAnimation {
      NumberAnimation {
        target: root
        property: "auraReach"
        to: 1.0
        duration: Style.duration(130)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: root
        property: "glowOpacity"
        to: 1.0
        duration: Style.duration(90)
        easing.type: Easing.OutCubic
      }
      SequentialAnimation {
        NumberAnimation {
          target: root
          property: "flashOpacity"
          from: 0.0
          to: 1.0
          duration: Style.duration(45)
          easing.type: Easing.OutCubic
        }
        NumberAnimation {
          target: root
          property: "flashOpacity"
          to: 0.35
          duration: Style.duration(85)
          easing.type: Easing.OutCubic
        }
      }
      NumberAnimation {
        target: root
        property: "rayProgress"
        from: 0.0
        to: 1.0
        duration: Style.duration(130)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: root
        property: "rayOpacity"
        from: 0.0
        to: 0.95
        duration: Style.duration(75)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: root
        property: "shockwaveProgress"
        from: 0.0
        to: 0.55
        duration: Style.duration(130)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: root
        property: "shockwaveOpacity"
        from: 0.85
        to: 0.42
        duration: Style.duration(130)
        easing.type: Easing.OutCubic
      }
    }

    // Phase 3 (440..1250ms): Warm power settle — shockwave finishes gliding out,
    // filaments retract cleanly, and the edge aura dissolves into silence.
    ParallelAnimation {
      NumberAnimation {
        target: root
        property: "shockwaveProgress"
        to: 1.0
        duration: Style.duration(260)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: root
        property: "shockwaveOpacity"
        to: 0.0
        duration: Style.duration(260)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: root
        property: "rayProgress"
        to: 0.15
        duration: Style.duration(620)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: root
        property: "rayOpacity"
        to: 0.0
        duration: Style.duration(560)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: root
        property: "flashOpacity"
        to: 0.0
        duration: Style.duration(340)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: root
        property: "auraReach"
        to: 0.24
        duration: Style.duration(810)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: root
        property: "glowOpacity"
        to: 0.0
        duration: Style.duration(810)
        easing.type: Easing.OutCubic
      }
    }
  }

  component EdgeSide: Item {
    id: side
    property bool isRight: false

    readonly property real maxAuraWidth: Math.min(200, Math.max(110, overlay.width * 0.115))
    readonly property real maxRayWidth: Math.min(210, Math.max(115, overlay.width * 0.12))
    readonly property real maxShockwaveX: Math.min(130, Math.max(75, overlay.width * 0.075))

    width: Math.ceil(Math.max(maxAuraWidth, maxRayWidth) + 24)
    height: parent.height
    clip: true

    // Mirror cleanly for the right edge so all GradientStops stay strictly
    // ascending (0.0 -> 1.0) and both sides are pixel-identical.
    transform: Scale {
      origin.x: side.width * 0.5
      xScale: side.isRight ? -1 : 1
    }

    // 1. Full-height soft atmospheric edge wash hugging the entire side.
    Rectangle {
      id: outerWash
      x: 0
      y: Math.round((side.height - height) * 0.5)
      width: Math.max(1, Math.round(side.maxAuraWidth * 0.62 * root.auraReach))
      height: Math.max(2, Math.round(side.height * root.railHeight))
      opacity: root.glowOpacity
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.00; color: Util.alpha(root.accentColor, 0.36) }
        GradientStop { position: 0.22; color: Util.alpha(root.accentColor, 0.18) }
        GradientStop { position: 0.52; color: Util.alpha(root.accentColor, 0.06) }
        GradientStop { position: 1.00; color: Util.alpha(root.accentColor, 0.00) }
      }
    }

    // 2. Mid-height lush rounded ambient bloom radiating smoothly inward.
    Rectangle {
      id: midBloom
      x: -radius
      y: Math.round((side.height - height) * 0.5)
      width: Math.max(2, Math.round(side.maxAuraWidth * 0.92 * root.auraReach) + radius)
      height: Math.max(2, Math.round(side.height * 0.80 * root.railHeight))
      radius: Math.min(height * 0.5, Math.round(side.maxAuraWidth * 0.42))
      opacity: root.glowOpacity
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.00; color: Util.alpha(root.accentColor, 0.50) }
        GradientStop { position: 0.36; color: Util.alpha(root.accentColor, 0.44) }
        GradientStop { position: 0.62; color: Util.alpha(root.accentColor, 0.18) }
        GradientStop { position: 0.82; color: Util.alpha(root.accentColor, 0.06) }
        GradientStop { position: 1.00; color: Util.alpha(root.accentColor, 0.00) }
      }
    }

    // 3. Center-focused bright plasma core for layered neon depth.
    Rectangle {
      id: hotCore
      x: -radius
      y: Math.round((side.height - height) * 0.5)
      width: Math.max(2, Math.round(side.maxAuraWidth * 1.05 * root.auraReach) + radius)
      height: Math.max(2, Math.round(side.height * 0.46 * root.railHeight))
      radius: Math.min(height * 0.5, Math.round(side.maxAuraWidth * 0.36))
      opacity: root.glowOpacity * (0.45 + 0.55 * root.flashOpacity)
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.00; color: Util.alpha(root.hotColor, 0.52) }
        GradientStop { position: 0.34; color: Util.alpha(root.hotColor, 0.44) }
        GradientStop { position: 0.60; color: Util.alpha(root.accentColor, 0.18) }
        GradientStop { position: 1.00; color: Util.alpha(root.accentColor, 0.00) }
      }
    }

    // 4. Sweeping inward shockwave line triggered on the relay snap.
    Rectangle {
      id: shockwave
      x: side.maxShockwaveX * root.shockwaveProgress
      y: Math.round((side.height - height) * 0.5)
      width: 2
      height: Math.max(2, Math.round(side.height * (0.86 - 0.14 * root.shockwaveProgress)))
      radius: 1
      opacity: root.shockwaveOpacity
      gradient: Gradient {
        orientation: Gradient.Vertical
        GradientStop { position: 0.00; color: Util.alpha(root.hotColor, 0.00) }
        GradientStop { position: 0.18; color: Util.alpha(root.accentColor, 0.65) }
        GradientStop { position: 0.50; color: Util.alpha(root.hotColor, 0.95) }
        GradientStop { position: 0.82; color: Util.alpha(root.accentColor, 0.65) }
        GradientStop { position: 1.00; color: Util.alpha(root.hotColor, 0.00) }
      }
    }

    // 5. Crisp tapered horizontal voltage filaments shooting inward from the edge.
    Repeater {
      model: root.filaments
      delegate: Item {
        required property var modelData
        readonly property real prog: ChargingModel.filamentProgress(root.rayProgress, modelData.delayFrac)
        readonly property real rayLen: Math.max(0, side.maxRayWidth * modelData.reachScale * prog)
        readonly property real coreH: modelData.thickness

        x: 0
        y: Math.round(side.height * modelData.yFrac - height * 0.5)
        width: Math.ceil(rayLen)
        height: Math.max(8, Math.ceil(coreH * 5))
        visible: rayLen > 1 && root.rayOpacity > 0.005
        opacity: root.rayOpacity * modelData.alphaScale

        // Soft halo behind each filament
        Rectangle {
          anchors.fill: parent
          radius: height * 0.5
          gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.00; color: Util.alpha(root.accentColor, 0.42) }
            GradientStop { position: 0.45; color: Util.alpha(root.accentColor, 0.14) }
            GradientStop { position: 1.00; color: Util.alpha(root.accentColor, 0.00) }
          }
        }

        // Razor-sharp hot core streak
        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          anchors.left: parent.left
          width: parent.width
          height: coreH
          radius: coreH * 0.5
          gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.00; color: Util.alpha(root.hotColor, 0.96) }
            GradientStop { position: 0.38; color: Util.alpha(root.accentColor, 0.72) }
            GradientStop { position: 1.00; color: Util.alpha(root.accentColor, 0.00) }
          }
        }
      }
    }

    // 6. Crisp 3px razor-bright voltage rail flush along the screen edge.
    Rectangle {
      id: edgeRail
      x: 0
      y: Math.round((side.height - height) * 0.5)
      width: 3
      height: Math.max(2, Math.round(side.height * root.railHeight))
      opacity: Math.min(1.0, root.glowOpacity * 0.85 + root.flashOpacity * 0.45)
      gradient: Gradient {
        orientation: Gradient.Vertical
        GradientStop { position: 0.00; color: Util.alpha(root.accentColor, 0.00) }
        GradientStop { position: 0.12; color: Util.alpha(root.accentColor, 0.82) }
        GradientStop { position: 0.50; color: Util.alpha(root.hotColor, 1.00) }
        GradientStop { position: 0.88; color: Util.alpha(root.accentColor, 0.82) }
        GradientStop { position: 1.00; color: Util.alpha(root.accentColor, 0.00) }
      }
    }
  }

  OverlayWindow {
    id: overlay
    shown: root.animating
    shownKeyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "omarchy-charging-edge"
    // Purely visual overlay: empty input mask so clicks/focus pass straight through.
    mask: Region {}

    onContentRevealedChanged: {
      if (overlay.contentRevealed && root.pendingStart) {
        root.startSequence()
      }
    }

    EdgeSide {
      anchors.left: parent.left
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      isRight: false
    }

    EdgeSide {
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      isRight: true
    }
  }
}
