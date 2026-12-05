import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// OmaLook: one panel for how the desktop looks. It holds no state of its own
// beyond three saved numbers; it drives two other plugins over their IPC
// targets, so each still works on its own:
//   Dot Matrice (io.github.labrat-0.dot-matrice)  dot colour, brightness, glow, waves
//   OmaFade     (io.github.labrat-0.omafade)      window opacity and borders
// A missing plugin just greys out its section with a hint.
BarWidget {
  id: root

  // Omarchy lets a plugin reach only its own service, so OmaLook talks to the
  // other two through their IPC targets: it polls their state while the panel
  // is open and sends changes, the latest value per command, one at a time.
  readonly property string dotsId: "io.github.labrat-0.dot-matrice"
  readonly property string fadeId: "io.github.labrat-0.omafade"
  property var dots: null      // { brightness, glow, waves, animationsOn, colorName, palette, themeActive }
  property var fade: null      // { level, opaque, hasWindow, targetIsVideo, globalBorderless, classText }
  property bool popupOpen: false
  property bool pushedSaved: false
  property var outbox: []      // [{ target, method, arg }], newest per target+method

  function parse(text) {
    var raw = String(text || "")
    if (raw.length > 16384) return null
    try { var v = JSON.parse(raw); return v && typeof v === "object" ? v : null } catch (e) { return null }
  }

  function applyDots(text) {
    var d = parse(text)
    if (!d || !d.palette || typeof d.palette !== "object") { dots = null; return }
    var palette = ({})
    for (var k in d.palette) if (/^[a-z-]{1,24}$/.test(k) && /^#[0-9a-f]{6}$/i.test(String(d.palette[k]))) palette[k] = d.palette[k]
    var next = {
      brightness: num(d.brightness, 2.6, 0.5, 5), glow: num(d.glow, 0.35, 0, 1), waves: num(d.waves, 0, 0, 1),
      animationsOn: d.animationsOn === true, themeActive: d.themeActive === true,
      colorName: palette[d.color] ? d.color : "white", palette: palette
    }
    // Keep what the user is dragging; the reply may be from before the drag.
    if (dots && pendingFor(dotsId)) { next.brightness = dots.brightness; next.glow = dots.glow; next.waves = dots.waves }
    var first = dots === null
    dots = next
    if (first) pushSaved()
  }

  function applyFade(text) {
    var f = parse(text)
    if (!f) { fade = null; return }
    var next = {
      level: Math.round(num(f.level, 100, 1, 100)), opaque: f.opaque === true,
      hasWindow: /^0x[0-9a-f]+$/i.test(String(f.address || "")), targetIsVideo: f.video === true,
      globalBorderless: f.globalBorderless === true,
      classText: String(f.className || "").replace(/[\x00-\x1f]/g, "").slice(0, 48)
    }
    if (fade && pendingFor(fadeId)) next.level = fade.level
    fade = next
  }

  function num(v, fallback, lo, hi) {
    var n = Number(v)
    return isFinite(n) ? Math.max(lo, Math.min(hi, n)) : fallback
  }

  function pendingFor(target) {
    if (sender.running && sender.target === target) return true
    for (var i = 0; i < outbox.length; i++) if (outbox[i].target === target) return true
    return false
  }

  function send(target, method, arg) {
    var next = outbox.filter(function(m) { return !(m.target === target && m.method === method) })
    next.push({ target: target, method: method, arg: arg === undefined ? "" : String(arg) })
    outbox = next
    pump()
  }
  function pump() {
    if (sender.running || outbox.length === 0) return
    var m = outbox[0]
    outbox = outbox.slice(1)
    sender.target = m.target
    sender.command = ["omarchy-shell", m.target, m.method].concat(m.arg !== "" ? [m.arg] : [])
    sender.running = true
  }

  // Dot settings are changed optimistically so sliders follow the finger.
  function setDots(key, value) {
    if (!dots) return
    var copy = Object.assign({}, dots); copy[key] = value; dots = copy
    var method = key === "brightness" ? "setBrightness" : key === "glow" ? "setGlow" : "setWaves"
    send(dotsId, method, Math.round(value * 100) / 100)
  }
  function setLevel(v) {
    if (!fade) return
    var copy = Object.assign({}, fade); copy.level = Math.round(v); copy.opaque = false; fade = copy
    send(fadeId, "set", Math.round(v))
  }

  // The saved look lives in this widget's own bar entry (shell.json). The
  // wallpaper starts from its defaults, so the saved values are pushed to it
  // whenever OmaLook first hears from it.
  function savedNumber(key, fallback, lo, hi) { return num(setting(key, fallback), fallback, lo, hi) }
  function pushSaved() {
    if (!dots || pushedSaved) return
    pushedSaved = true
    setDots("brightness", savedNumber("dotBrightness", 2.6, 0.5, 5))
    setDots("glow", savedNumber("dotGlow", 0.35, 0, 1))
    setDots("waves", savedNumber("dotWaves", 0, 0, 1))
  }
  function save(key, value) {
    var api = bar && bar.shell
    var entry = ({}); entry[key] = Math.round(value * 100) / 100
    if (api && typeof api.updateEntryInline === "function") api.updateEntryInline("labrat.omalook", entry)
  }

  function refresh() {
    if (!dotsPoll.running) dotsPoll.running = true
    if (!fadePoll.running) fadePoll.running = true
  }

  Process {
    id: dotsPoll
    command: ["omarchy-shell", root.dotsId, "settings"]
    stdout: StdioCollector { id: dotsOut; waitForEnd: true }
    onExited: function(code) { root.applyDots(code === 0 ? dotsOut.text : "") }
  }
  Process {
    id: fadePoll
    command: ["omarchy-shell", root.fadeId, "status"]
    stdout: StdioCollector { id: fadeOut; waitForEnd: true }
    onExited: function(code) { root.applyFade(code === 0 ? fadeOut.text : "") }
  }
  Process {
    id: sender
    property string target: ""
    onExited: { sender.target = ""; root.pump() }
  }
  // Once at start (to push the saved look), then every second while open.
  Timer { interval: 1000; repeat: true; running: true; triggeredOnStart: true
          onTriggered: if (root.popupOpen || !root.pushedSaved) root.refresh() }

  readonly property color ink: bar ? bar.foreground : Commons.Color.foreground
  readonly property color barInk: bar ? bar.barForeground : "white"
  readonly property color dim: Qt.darker(ink, 1.45)
  readonly property string face: bar ? bar.fontFamily : ""
  readonly property bool dotsReady: dots !== null && dots.themeActive === true
  readonly property string dotHex: dots && dots.palette ? (dots.palette[dots.colorName] || "#f4f4f5") : "#f4f4f5"
  readonly property bool fadeReady: fade !== null && fade.hasWindow === true
  readonly property bool video: fadeReady && fade.targetIsVideo === true

  function titleCase(name) {
    return String(name || "").split("-").map(function(w) { return w.charAt(0).toUpperCase() + w.slice(1) }).join(" ")
  }

  readonly property string tooltipText: {
    var parts = []
    if (dotsReady) parts.push(titleCase(dots.colorName) + " dots")
    if (fadeReady) parts.push(video ? "video, solid" : (fade.opaque ? "opaque" : fade.level + "% window"))
    return "OmaLook" + (parts.length ? " · " + parts.join(" · ") : "")
  }

  function close() { popupOpen = false }
  function open() { popupOpen = true; refresh() }
  function toggle() { popupOpen ? close() : open() }

  implicitWidth: vertical ? barSize : button.implicitWidth
  implicitHeight: vertical ? button.implicitHeight : barSize

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    iconComponent: Component {
      Item {
        Text {
          textFormat: Text.PlainText
          anchors.centerIn: parent
          text: "󰏘"
          color: root.dotsReady ? root.dotHex : root.barInk
          font.family: root.face
          font.pixelSize: Style.space(15)
        }
      }
    }
    slotSize: Style.bar.statusSlot
    tooltipText: root.tooltipText
    onPressed: function(buttonCode) { root.toggle() }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    Aurora { anchors.fill: parent; z: -1; running: root.popupOpen }
    contentWidth: popup.fittedContentWidth(Style.space(340))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(10)

      // ---------------------------------------------------------------- hero
      Row {
        width: parent.width
        spacing: Style.space(10)

        Text {
          textFormat: Text.PlainText
          text: "󰏘"
          color: root.dotsReady ? root.dotHex : root.ink
          font.family: root.face
          font.pixelSize: Style.space(26)
          anchors.verticalCenter: parent.verticalCenter
        }

        Column {
          width: parent.width - Style.space(40)
          spacing: Style.space(2)
          anchors.verticalCenter: parent.verticalCenter
          Text {
            textFormat: Text.PlainText
            text: "OmaLook"
            color: root.ink
            font.family: root.face
            font.pixelSize: Style.font.subtitle
            font.bold: true
          }
          Text {
            width: parent.width
            textFormat: Text.PlainText
            text: root.tooltipText.replace(/^OmaLook( · )?/, "") || "Dots and windows"
            color: root.dim
            font.family: root.face
            font.pixelSize: Style.font.caption
            elide: Text.ElideRight
          }
        }
      }

      // ---------------------------------------------------------------- dots
      PanelSectionHeader { text: "DOTS"; foreground: root.ink; fontFamily: root.face }

      Text {
        visible: !root.dotsReady
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: root.dots ? "Switch to the Dot Matrice theme to use these." : "Needs the Dot Matrice wallpaper plugin."
        color: root.dim
        font.family: root.face
        font.pixelSize: Style.font.caption
      }

      Column {
        visible: root.dotsReady
        width: parent.width
        spacing: Style.space(8)

        // Colour swatches, by name: the colour is the theme's background.
        Flow {
          width: parent.width
          spacing: Style.space(6)
          Repeater {
            model: root.dots && root.dots.palette ? Object.keys(root.dots.palette) : []
            Rectangle {
              id: swatch
              required property string modelData
              readonly property bool current: root.dots && root.dots.colorName === modelData
              width: Style.space(26)
              height: width
              radius: width / 2
              color: "transparent"
              border.width: current ? 2 : 1
              border.color: current ? root.ink : Qt.darker(root.ink, 2.4)
              Rectangle {
                anchors.centerIn: parent
                width: parent.width - Style.space(8)
                height: width
                radius: width / 2
                color: root.dots.palette[swatch.modelData]
              }
              MouseArea {
                id: swatchMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (root.dots) { root.send(root.dotsId, "setColor", swatch.modelData); var c = Object.assign({}, root.dots); c.colorName = swatch.modelData; root.dots = c }
                onEntered: swatchName.hovered = swatch.modelData
                onExited: if (swatchName.hovered === swatch.modelData) swatchName.hovered = ""
              }
            }
          }
        }

        Text {
          id: swatchName
          property string hovered: ""
          textFormat: Text.PlainText
          text: root.titleCase(hovered || (root.dots ? root.dots.colorName : ""))
          color: root.dim
          font.family: root.face
          font.pixelSize: Style.font.caption
        }

        LookRow {
          label: "Brightness"
          valueText: Math.round(slider.liveValue) + "%"
          LookSlider {
            id: slider
            width: parent.width
            height: Style.space(30)
            color: root.dotHex
            minimum: 20; maximum: 200; step: 5
            value: root.dots ? Math.round(root.dots.brightness / 2.6 * 100) : 100
            onMoved: function(v) { root.setDots("brightness", v / 100 * 2.6) }
            onReleased: function(v) { root.setDots("brightness", v / 100 * 2.6); root.save("dotBrightness", v / 100 * 2.6) }
            onRightClicked: { root.setDots("brightness", 2.6); root.save("dotBrightness", 2.6) }
          }
        }

        LookRow {
          label: "Cursor glow"
          valueText: Math.round(glowSlider.liveValue) === 0 ? "off" : Math.round(glowSlider.liveValue) + "%"
          LookSlider {
            id: glowSlider
            width: parent.width
            height: Style.space(30)
            color: root.dotHex
            minimum: 0; maximum: 100; step: 5
            value: root.dots ? Math.round(root.dots.glow * 100) : 35
            onMoved: function(v) { root.setDots("glow", v / 100) }
            onReleased: function(v) { root.setDots("glow", v / 100); root.save("dotGlow", v / 100) }
            onRightClicked: { root.setDots("glow", 0.35); root.save("dotGlow", 0.35) }
          }
        }

        LookRow {
          label: "Waves"
          valueText: !root.dots || !root.dots.animationsOn ? "needs animations"
            : (Math.round(wavesSlider.liveValue) === 0 ? "off" : Math.round(wavesSlider.liveValue) + "%")
          LookSlider {
            id: wavesSlider
            width: parent.width
            height: Style.space(30)
            color: root.dotHex
            enabled: root.dots && root.dots.animationsOn
            opacity: enabled ? 1 : 0.4
            minimum: 0; maximum: 100; step: 5
            value: root.dots ? Math.round(root.dots.waves * 100) : 0
            onMoved: function(v) { root.setDots("waves", v / 100) }
            onReleased: function(v) { root.setDots("waves", v / 100); root.save("dotWaves", v / 100) }
            onRightClicked: { root.setDots("waves", 0); root.save("dotWaves", 0) }
          }
        }

        Text {
          visible: root.dots && !root.dots.animationsOn
          width: parent.width
          wrapMode: Text.WordWrap
          textFormat: Text.PlainText
          text: "Waves follow Omarchy's animations setting, which is off (omarchy toggle animations). Moving waves redraw the wallpaper all the time."
          color: root.dim
          font.family: root.face
          font.pixelSize: Style.font.caption
        }
      }

      PanelSeparator { foreground: root.ink }

      // ------------------------------------------------------------- windows
      PanelSectionHeader { text: "WINDOW"; foreground: root.ink; fontFamily: root.face }

      Text {
        visible: !root.fadeReady
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: root.fade ? "Focus a window to change its transparency." : "Needs the OmaFade plugin."
        color: root.dim
        font.family: root.face
        font.pixelSize: Style.font.caption
      }

      Column {
        visible: root.fadeReady
        width: parent.width
        spacing: Style.space(8)

        LookRow {
          label: root.fade ? (root.fade.classText || "Window") : "Window"
          valueText: root.video ? "video, kept solid" : (root.fade && root.fade.opaque ? "opaque"
            : Math.round(opacitySlider.dragging ? opacitySlider.liveValue : (root.fade ? root.fade.level : 100)) + "%")
          LookSlider {
            id: opacitySlider
            width: parent.width
            height: Style.space(30)
            color: root.ink
            minimum: 15; maximum: 100; step: 1
            value: root.fade ? root.fade.level : 100
            enabled: !root.video
            opacity: root.video || (root.fade && root.fade.opaque) ? 0.45 : 1
            onMoved: function(v) { root.setLevel(v) }
            onReleased: function(v) { root.setLevel(v) }
            onRightClicked: root.send(root.fadeId, "reset")
          }
        }

        Row {
          width: parent.width
          spacing: Style.space(6)
          Repeater {
            model: [100, 90, 80, 70, 50]
            Button {
              required property int modelData
              width: (parent.width - Style.space(6) * 4) / 5
              text: String(modelData)
              bordered: true
              enabled: !root.video
              selected: root.fade && !root.fade.opaque && root.fade.level === modelData
              foreground: root.ink
              fontFamily: root.face
              fontSize: Style.font.body
              horizontalPadding: Style.space(4)
              onClicked: root.setLevel(modelData)
            }
          }
        }

        Toggle {
          width: parent.width
          label: "Borderless everywhere"
          description: "Every window on every workspace, new ones too."
          checked: root.fade ? root.fade.globalBorderless : false
          foreground: root.ink
          fontFamily: root.face
          titleSize: Style.font.body
          descriptionSize: Style.font.caption
          onClicked: if (root.fade) { root.send(root.fadeId, "borderlessall"); var c = Object.assign({}, root.fade); c.globalBorderless = !c.globalBorderless; root.fade = c }
        }

        Row {
          width: parent.width
          spacing: Style.space(8)
          Button {
            width: (parent.width - Style.space(8)) / 2
            text: "This level on all windows"
            bordered: true
            foreground: root.ink
            fontFamily: root.face
            fontSize: Style.font.bodySmall
            onClicked: if (root.fade) root.send(root.fadeId, "all", root.fade.level)
          }
          Button {
            width: (parent.width - Style.space(8)) / 2
            text: "All solid"
            bordered: true
            foreground: root.ink
            fontFamily: root.face
            fontSize: Style.font.bodySmall
            onClicked: root.send(root.fadeId, "clear")
          }
        }

        Text {
          width: parent.width
          wrapMode: Text.WordWrap
          textFormat: Text.PlainText
          text: "Videos always stay solid."
          color: root.dim
          font.family: root.face
          font.pixelSize: Style.font.caption
        }
      }
    }
  }

  // A labelled slider row: name on the left, value on the right, slider below.
  component LookRow: Column {
    id: lookRow
    property string label: ""
    property string valueText: ""
    default property alias content: holder.data
    width: parent ? parent.width : 0
    spacing: Style.space(2)
    Item {
      width: parent.width
      implicitHeight: rowLabel.implicitHeight
      Text {
        id: rowLabel
        anchors.left: parent.left
        width: parent.width * 0.6
        textFormat: Text.PlainText
        text: lookRow.label
        color: root.ink
        font.family: root.face
        font.pixelSize: Style.font.body
        elide: Text.ElideRight
      }
      Text {
        anchors.right: parent.right
        textFormat: Text.PlainText
        text: lookRow.valueText
        color: root.dim
        font.family: root.face
        font.pixelSize: Style.font.caption
        font.bold: true
      }
    }
    Item {
      id: holder
      width: parent.width
      implicitHeight: childrenRect.height
    }
  }
}
