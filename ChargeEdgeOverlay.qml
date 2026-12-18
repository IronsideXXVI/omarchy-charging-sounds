pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as ChargingModel

// Fullscreen, click-through screen-edge charging animation synced to Volt Intake
// (1.25s), themed live to Omarchy's active window-outline accent color
// (`Commons.Color.accent`). Supports multiple preview styles via `trigger(style)`.
Item {
  id: root

  property bool animating: false
  property bool pendingStart: false
  property string activeStyle: "filaments"

  // Master normalized timeline 0.0 -> 1.0 (1250 ms) synced to Volt Intake:
  //   0.00..0.25 (0..310ms):   electric inhale
  //   0.25..0.35 (310..440ms): relay snap crest
  //   0.35..1.00 (440..1250ms): warm power settle
  property real timeline: 0.0

  // Driven by chargeSequence for declarative GPU layers
  property real railHeight: 0.0
  property real auraReach: 0.0
  property real glowOpacity: 0.0
  property real flashOpacity: 0.0
  property real rayProgress: 0.0
  property real rayOpacity: 0.0
  property real shockwaveProgress: 0.0
  property real shockwaveOpacity: 0.0

  // Deterministic pseudo-random seed per trigger so bolts/sparks feel alive
  property int fxSeed: 1

  readonly property color accentColor: Commons.Color.accent
  readonly property color hotColor: Util.mix(accentColor, Commons.Color.foreground, 0.45)
  readonly property var filaments: ChargingModel.edgeFilaments()
  readonly property bool usesCanvas: activeStyle === "plasma-bolts"
                                  || activeStyle === "pulse-waves"
                                  || activeStyle === "spark-burst"
                                  || activeStyle === "corner-clamp"
                                  || activeStyle === "perimeter-surge"

  function resetValues() {
    timeline = 0.0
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
    timelineAnim.stop()
    resetValues()
    fxSeed = (fxSeed * 1664525 + 1013904223) & 0x7fffffff
    if (fxSeed === 0) fxSeed = 1337
    chargeSequence.start()
    timelineAnim.start()
  }

  function trigger(styleName) {
    if (Style.duration(100) <= 0) {
      return
    }
    if (styleName && String(styleName).length > 0) {
      activeStyle = String(styleName)
    }
    chargeSequence.stop()
    timelineAnim.stop()
    resetValues()
    pendingStart = true
    animating = true
    if (overlay.contentRevealed) {
      startSequence()
    } else {
      revealGuardTimer.restart()
    }
  }

  onTimelineChanged: {
    if (animating && usesCanvas) {
      fxCanvas.requestPaint()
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

  NumberAnimation {
    id: timelineAnim
    target: root
    property: "timeline"
    from: 0.0
    to: 1.0
    duration: Style.duration(1250)
    easing.type: Easing.Linear
  }

  SequentialAnimation {
    id: chargeSequence
    onFinished: {
      root.resetValues()
      root.animating = false
    }

    // Phase 1 (0..310ms): Electric inhale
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

    // Phase 2 (310..440ms): Relay snap crest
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

    // Phase 3 (440..1250ms): Warm power settle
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
    property bool showLines: true
    property real auraBoost: 1.0

    readonly property real maxAuraWidth: Math.min(220, Math.max(115, overlay.width * 0.12)) * auraBoost
    readonly property real maxRayWidth: Math.min(210, Math.max(115, overlay.width * 0.12))
    readonly property real maxShockwaveX: Math.min(130, Math.max(75, overlay.width * 0.075))

    width: Math.ceil(Math.max(maxAuraWidth, maxRayWidth) + 28)
    height: parent.height
    clip: true

    transform: Scale {
      origin.x: side.width * 0.5
      xScale: side.isRight ? -1 : 1
    }

    // 1. Full-height soft atmospheric edge wash
    Rectangle {
      x: 0
      y: Math.round((side.height - height) * 0.5)
      width: Math.max(1, Math.round(side.maxAuraWidth * 0.65 * root.auraReach))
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

    // 2. Mid-height lush rounded ambient bloom
    Rectangle {
      x: -radius
      y: Math.round((side.height - height) * 0.5)
      width: Math.max(2, Math.round(side.maxAuraWidth * 0.94 * root.auraReach) + radius)
      height: Math.max(2, Math.round(side.height * 0.80 * root.railHeight))
      radius: Math.min(height * 0.5, Math.round(side.maxAuraWidth * 0.42))
      opacity: root.glowOpacity
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.00; color: Util.alpha(root.accentColor, 0.52) }
        GradientStop { position: 0.36; color: Util.alpha(root.accentColor, 0.44) }
        GradientStop { position: 0.62; color: Util.alpha(root.accentColor, 0.18) }
        GradientStop { position: 0.82; color: Util.alpha(root.accentColor, 0.06) }
        GradientStop { position: 1.00; color: Util.alpha(root.accentColor, 0.00) }
      }
    }

    // 3. Center-focused hot plasma core
    Rectangle {
      x: -radius
      y: Math.round((side.height - height) * 0.5)
      width: Math.max(2, Math.round(side.maxAuraWidth * 1.08 * root.auraReach) + radius)
      height: Math.max(2, Math.round(side.height * 0.48 * root.railHeight))
      radius: Math.min(height * 0.5, Math.round(side.maxAuraWidth * 0.36))
      opacity: root.glowOpacity * (0.45 + 0.55 * root.flashOpacity)
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.00; color: Util.alpha(root.hotColor, 0.54) }
        GradientStop { position: 0.34; color: Util.alpha(root.hotColor, 0.44) }
        GradientStop { position: 0.60; color: Util.alpha(root.accentColor, 0.18) }
        GradientStop { position: 1.00; color: Util.alpha(root.accentColor, 0.00) }
      }
    }

    // 4. Sweeping inward shockwave line (filaments style only)
    Rectangle {
      visible: side.showLines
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

    // 5. Tapered horizontal voltage filaments (filaments style only)
    Repeater {
      model: side.showLines ? root.filaments : []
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

    // 6. Crisp 3px voltage rail flush along screen edge
    Rectangle {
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
    mask: Region {}

    onContentRevealedChanged: {
      if (overlay.contentRevealed && root.pendingStart) {
        root.startSequence()
      }
    }

    // Declarative left/right edge aura (used directly by `filaments` and `pure-glow`,
    // and as subtle backing glow for `spark-burst` and `plasma-bolts`).
    EdgeSide {
      visible: root.activeStyle === "filaments"
            || root.activeStyle === "pure-glow"
            || root.activeStyle === "spark-burst"
            || root.activeStyle === "plasma-bolts"
      showLines: root.activeStyle === "filaments"
      auraBoost: root.activeStyle === "pure-glow" ? 1.25
               : (root.activeStyle === "plasma-bolts" ? 0.72 : 1.0)
      anchors.left: parent.left
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      isRight: false
    }

    EdgeSide {
      visible: root.activeStyle === "filaments"
            || root.activeStyle === "pure-glow"
            || root.activeStyle === "spark-burst"
            || root.activeStyle === "plasma-bolts"
      showLines: root.activeStyle === "filaments"
      auraBoost: root.activeStyle === "pure-glow" ? 1.25
               : (root.activeStyle === "plasma-bolts" ? 0.72 : 1.0)
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      isRight: true
    }

    // Procedural Canvas layer for curved waves, forked lightning, sparks,
    // corner-clamp collision, and full-perimeter surge.
    Canvas {
      id: fxCanvas
      anchors.fill: parent
      visible: root.usesCanvas && root.animating

      function rgbaStr(c, a) {
        var alpha = Math.max(0, Math.min(1, a))
        return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + alpha.toFixed(4) + ")"
      }

      function easeOutCubic(x) {
        var u = Math.max(0, Math.min(1, x))
        return 1 - Math.pow(1 - u, 3)
      }

      function makeRng(seed) {
        var s = (seed | 0) || 1
        return function() {
          s = (s * 1664525 + 1013904223) & 0x7fffffff
          return s / 0x7fffffff
        }
      }

      function drawPlasmaBolts(ctx, w, h, t) {
        // Active chiefly around inhale build + snap crackle (0.14..0.82)
        if (t < 0.08 || t > 0.88) return
        var snap = t < 0.26
          ? easeOutCubic((t - 0.08) / 0.18) * 0.65
          : Math.exp(-(t - 0.26) / 0.22)
        if (snap < 0.02) return

        // Step jitter every ~45ms so lightning flickers crisply like real arcs
        var step = Math.floor(t * 26)
        var rng = makeRng(root.fxSeed ^ (step * 7919))

        for (var sideIdx = 0; sideIdx < 2; sideIdx++) {
          var isR = sideIdx === 1
          var dir = isR ? -1 : 1
          var edgeX = isR ? w : 0

          // 3 forked bolts per side
          var origins = [0.24, 0.50, 0.76]
          for (var b = 0; b < origins.length; b++) {
            var y0 = h * (origins[b] + (rng() - 0.5) * 0.08)
            var maxReach = Math.min(200, w * 0.125) * (b === 1 ? 1.15 : 0.82) * (0.45 + 0.55 * snap)
            var segs = 7
            var pts = [{ x: edgeX, y: y0 }]
            var curX = edgeX
            var curY = y0
            for (var s = 1; s <= segs; s++) {
              var frac = s / segs
              curX = edgeX + dir * (maxReach * frac)
              curY += (rng() - 0.5) * 34 * (1.0 - frac * 0.35)
              pts.push({ x: curX, y: curY })
            }

            // Outer soft neon glow pass
            ctx.beginPath()
            ctx.moveTo(pts[0].x, pts[0].y)
            for (var i = 1; i < pts.length; i++) ctx.lineTo(pts[i].x, pts[i].y)
            ctx.strokeStyle = rgbaStr(root.accentColor, 0.38 * snap)
            ctx.lineWidth = 8
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            ctx.stroke()

            // Crisp bright hot core pass
            ctx.strokeStyle = rgbaStr(root.hotColor, 0.92 * snap)
            ctx.lineWidth = 2.0
            ctx.stroke()

            // Short secondary fork branching off midpoint
            if (pts.length > 4) {
              var mid = pts[3]
              var fx1 = mid.x + dir * (18 + rng() * 28)
              var fy1 = mid.y + (rng() < 0.5 ? -1 : 1) * (16 + rng() * 26)
              var fx2 = fx1 + dir * (14 + rng() * 22)
              var fy2 = fy1 + (rng() - 0.5) * 24
              ctx.beginPath()
              ctx.moveTo(mid.x, mid.y)
              ctx.lineTo(fx1, fy1)
              ctx.lineTo(fx2, fy2)
              ctx.strokeStyle = rgbaStr(root.accentColor, 0.28 * snap)
              ctx.lineWidth = 5
              ctx.stroke()
              ctx.strokeStyle = rgbaStr(root.hotColor, 0.72 * snap)
              ctx.lineWidth = 1.3
              ctx.stroke()
            }
          }
        }
      }

      function drawPulseWaves(ctx, w, h, t) {
        // Soft edge glow backing + 3 curved magnetic flux arcs rippling inward
        var baseFade = t < 0.24 ? easeOutCubic(t / 0.24) : Math.pow(Math.max(0, 1 - (t - 0.24) / 0.76), 1.6)
        var maxReach = Math.min(240, w * 0.15)

        for (var sideIdx = 0; sideIdx < 2; sideIdx++) {
          var isR = sideIdx === 1
          ctx.save()
          if (isR) {
            ctx.translate(w, 0)
            ctx.scale(-1, 1)
          }

          // Subtle curved radial glow right at edge center
          var grad = ctx.createRadialGradient(0, h * 0.5, 4, 0, h * 0.5, maxReach * 1.15)
          grad.addColorStop(0.0, rgbaStr(root.hotColor, 0.42 * baseFade))
          grad.addColorStop(0.35, rgbaStr(root.accentColor, 0.24 * baseFade))
          grad.addColorStop(1.0, rgbaStr(root.accentColor, 0.0))
          ctx.fillStyle = grad
          ctx.fillRect(0, 0, maxReach * 1.25, h)

          // 3 staggered curved magnetic flux arcs launching around the 0.24 snap
          var starts = [0.16, 0.25, 0.36]
          var spans = [0.46, 0.52, 0.56]
          for (var k = 0; k < starts.length; k++) {
            var local = (t - starts[k]) / spans[k]
            if (local <= 0 || local >= 1) continue
            var u = easeOutCubic(local)
            var alpha = Math.sin(Math.PI * Math.min(1, local)) * (1 - local * 0.45) * (k === 1 ? 0.95 : 0.72)
            var bulge = 18 + maxReach * (0.65 + k * 0.18) * u
            var yMargin = h * (0.06 + 0.08 * u)

            // Outer soft halo arc
            ctx.beginPath()
            ctx.moveTo(0, yMargin)
            ctx.quadraticCurveTo(bulge * 1.65, h * 0.5, 0, h - yMargin)
            ctx.strokeStyle = rgbaStr(root.accentColor, 0.28 * alpha)
            ctx.lineWidth = 10 - k * 2
            ctx.lineCap = "round"
            ctx.stroke()

            // Crisp luminous flux line
            ctx.strokeStyle = rgbaStr(root.hotColor, 0.90 * alpha)
            ctx.lineWidth = 2.4 - k * 0.4
            ctx.stroke()
          }
          ctx.restore()
        }
      }

      function drawCornerClamp(ctx, w, h, t) {
        // Phase 1 (0..0.25): twin beams race from top & bottom corners toward center
        // Phase 2 (0.25..1.0): collide at center -> luminous central bloom + ripple!
        var race = easeOutCubic(Math.min(1, t / 0.25))
        var post = Math.max(0, (t - 0.25) / 0.75)
        var fade = t < 0.25 ? 1.0 : Math.pow(1 - post, 1.7)
        var burst = t >= 0.24 ? easeOutCubic(Math.min(1, (t - 0.24) / 0.14)) * Math.pow(1 - post, 1.5) : 0
        var maxBloom = Math.min(240, w * 0.15)

        for (var sideIdx = 0; sideIdx < 2; sideIdx++) {
          var isR = sideIdx === 1
          ctx.save()
          if (isR) {
            ctx.translate(w, 0)
            ctx.scale(-1, 1)
          }

          // Top and bottom racing edge beams meeting at h * 0.5
          var halfLen = (h * 0.5) * race
          var beamW = 5 + 3 * burst
          var gTop = ctx.createLinearGradient(0, 0, 0, halfLen)
          gTop.addColorStop(0.0, rgbaStr(root.accentColor, 0.15 * fade))
          gTop.addColorStop(0.85, rgbaStr(root.accentColor, 0.85 * fade))
          gTop.addColorStop(1.0, rgbaStr(root.hotColor, 1.0 * fade))
          ctx.fillStyle = gTop
          ctx.fillRect(0, 0, beamW, halfLen)

          var gBot = ctx.createLinearGradient(0, h, 0, h - halfLen)
          gBot.addColorStop(0.0, rgbaStr(root.accentColor, 0.15 * fade))
          gBot.addColorStop(0.85, rgbaStr(root.accentColor, 0.85 * fade))
          gBot.addColorStop(1.0, rgbaStr(root.hotColor, 1.0 * fade))
          ctx.fillStyle = gBot
          ctx.fillRect(0, h - halfLen, beamW, halfLen)

          // Soft full-edge aura following the racing beams
          var washW = 60 + 70 * burst
          var gWash = ctx.createLinearGradient(0, 0, washW, 0)
          gWash.addColorStop(0.0, rgbaStr(root.accentColor, 0.34 * fade))
          gWash.addColorStop(0.45, rgbaStr(root.accentColor, 0.12 * fade))
          gWash.addColorStop(1.0, rgbaStr(root.accentColor, 0.0))
          ctx.fillStyle = gWash
          ctx.fillRect(0, 0, washW, halfLen)
          ctx.fillRect(0, h - halfLen, washW, halfLen)

          // Collision bloom at center right on the 0.25 snap!
          if (burst > 0.01) {
            var rad = maxBloom * (0.45 + 0.65 * easeOutCubic(post))
            var gBurst = ctx.createRadialGradient(0, h * 0.5, 2, 0, h * 0.5, rad)
            gBurst.addColorStop(0.0, rgbaStr(root.hotColor, 0.82 * burst))
            gBurst.addColorStop(0.32, rgbaStr(root.accentColor, 0.42 * burst))
            gBurst.addColorStop(0.70, rgbaStr(root.accentColor, 0.10 * burst))
            gBurst.addColorStop(1.0, rgbaStr(root.accentColor, 0.0))
            ctx.fillStyle = gBurst
            ctx.fillRect(0, h * 0.5 - rad, rad, rad * 2)

            // Crisp expanding semicircle collision shockwave
            var ringR = 20 + maxBloom * 0.95 * easeOutCubic(post * 1.4)
            var ringA = Math.max(0, 1 - post * 2.1) * 0.85
            if (ringA > 0.01) {
              ctx.beginPath()
              ctx.arc(0, h * 0.5, ringR, -Math.PI * 0.5, Math.PI * 0.5)
              ctx.strokeStyle = rgbaStr(root.accentColor, 0.30 * ringA)
              ctx.lineWidth = 7
              ctx.stroke()
              ctx.strokeStyle = rgbaStr(root.hotColor, 0.92 * ringA)
              ctx.lineWidth = 2
              ctx.stroke()
            }
          }
          ctx.restore()
        }
      }

      function drawSparkBurst(ctx, w, h, t) {
        if (t < 0.20) return
        var u = (t - 0.20) / 0.80
        var rng = makeRng(root.fxSeed)
        var maxDist = Math.min(230, w * 0.145)

        for (var sideIdx = 0; sideIdx < 2; sideIdx++) {
          var isR = sideIdx === 1
          var dir = isR ? -1 : 1
          var edgeX = isR ? w : 0

          for (var p = 0; p < 18; p++) {
            var yBase = h * (0.12 + rng() * 0.76)
            var speed = 0.45 + rng() * 0.95
            var driftY = (rng() - 0.5) * 90
            var size = 1.6 + rng() * 2.6
            var delay = rng() * 0.14
            var life = 0.45 + rng() * 0.45
            var lp = (u - delay) / life
            if (lp <= 0 || lp >= 1) continue

            var move = easeOutCubic(lp)
            var x = edgeX + dir * (6 + maxDist * speed * move)
            var y = yBase + driftY * move
            var alpha = Math.sin(Math.PI * Math.min(1, lp * 1.25)) * (1 - lp)
            var tailLen = 14 + 26 * (1 - lp) * speed

            // Short crisp velocity streak behind each spark
            var g = ctx.createLinearGradient(x, y, x - dir * tailLen, y)
            g.addColorStop(0.0, rgbaStr(root.hotColor, 0.92 * alpha))
            g.addColorStop(0.4, rgbaStr(root.accentColor, 0.45 * alpha))
            g.addColorStop(1.0, rgbaStr(root.accentColor, 0.0))
            ctx.strokeStyle = g
            ctx.lineWidth = size
            ctx.lineCap = "round"
            ctx.beginPath()
            ctx.moveTo(x, y)
            ctx.lineTo(x - dir * tailLen, y - driftY * 0.08 * (1 - lp))
            ctx.stroke()

            // Bright spark head
            ctx.fillStyle = rgbaStr(root.hotColor, 0.95 * alpha)
            ctx.beginPath()
            ctx.arc(x, y, size * 0.85, 0, Math.PI * 2)
            ctx.fill()
          }
        }
      }

      function drawPerimeterSurge(ctx, w, h, t) {
        // Left & right ignite (0..0.26), then wrap cleanly across top & bottom
        // to illuminate the full screen outline like a glowing Omarchy window border!
        var sideProg = easeOutCubic(Math.min(1, t / 0.26))
        var wrapProg = t > 0.24 ? easeOutCubic(Math.min(1, (t - 0.24) / 0.24)) : 0
        var fade = t < 0.26 ? easeOutCubic(t / 0.18) : Math.pow(Math.max(0, 1 - (t - 0.26) / 0.74), 1.55)
        var flash = t >= 0.24 && t <= 0.48 ? Math.sin(Math.PI * (t - 0.24) / 0.24) : 0
        if (fade <= 0.005) return

        var edgeW = 72 + 44 * flash
        var topW = 42 + 24 * flash

        // Left & right soft inward aura
        var hSpan = h * sideProg
        var yTop = (h - hSpan) * 0.5
        for (var s = 0; s < 2; s++) {
          ctx.save()
          if (s === 1) { ctx.translate(w, 0); ctx.scale(-1, 1) }
          var gl = ctx.createLinearGradient(0, 0, edgeW, 0)
          gl.addColorStop(0.0, rgbaStr(root.accentColor, (0.46 + 0.22 * flash) * fade))
          gl.addColorStop(0.35, rgbaStr(root.accentColor, 0.18 * fade))
          gl.addColorStop(1.0, rgbaStr(root.accentColor, 0.0))
          ctx.fillStyle = gl
          ctx.fillRect(0, yTop, edgeW, hSpan)

          // Razor border rail
          ctx.fillStyle = rgbaStr(root.hotColor, (0.85 + 0.15 * flash) * fade)
          ctx.fillRect(0, yTop, 3, hSpan)
          ctx.restore()
        }

        // Top & bottom borders sweeping inward from left & right corners to meet at center
        if (wrapProg > 0.005) {
          var halfW = (w * 0.5) * wrapProg
          // Top edge
          var gt = ctx.createLinearGradient(0, 0, 0, topW)
          gt.addColorStop(0.0, rgbaStr(root.accentColor, 0.36 * fade))
          gt.addColorStop(0.45, rgbaStr(root.accentColor, 0.10 * fade))
          gt.addColorStop(1.0, rgbaStr(root.accentColor, 0.0))
          ctx.fillStyle = gt
          ctx.fillRect(0, 0, halfW, topW)
          ctx.fillRect(w - halfW, 0, halfW, topW)
          ctx.fillStyle = rgbaStr(root.hotColor, 0.88 * fade)
          ctx.fillRect(0, 0, halfW, 3)
          ctx.fillRect(w - halfW, 0, halfW, 3)

          // Bottom edge
          var gb = ctx.createLinearGradient(0, h, 0, h - topW)
          gb.addColorStop(0.0, rgbaStr(root.accentColor, 0.36 * fade))
          gb.addColorStop(0.45, rgbaStr(root.accentColor, 0.10 * fade))
          gb.addColorStop(1.0, rgbaStr(root.accentColor, 0.0))
          ctx.fillStyle = gb
          ctx.fillRect(0, h - topW, halfW, topW)
          ctx.fillRect(w - halfW, h - topW, halfW, topW)
          ctx.fillStyle = rgbaStr(root.hotColor, 0.88 * fade)
          ctx.fillRect(0, h - 3, halfW, 3)
          ctx.fillRect(w - halfW, h - 3, halfW, 3)
        }
      }

      onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        if (!root.animating || width <= 0 || height <= 0) return

        var style = root.activeStyle
        var t = root.timeline
        if (style === "plasma-bolts") drawPlasmaBolts(ctx, width, height, t)
        else if (style === "pulse-waves") drawPulseWaves(ctx, width, height, t)
        else if (style === "corner-clamp") drawCornerClamp(ctx, width, height, t)
        else if (style === "spark-burst") drawSparkBurst(ctx, width, height, t)
        else if (style === "perimeter-surge") drawPerimeterSurge(ctx, width, height, t)
      }
    }
  }
}
