import QtQuick
import qs.Commons
import qs.Commons as Commons

// A thin neon slider: a hairline track, a lit segment with a soft glow under
// it, and a small ringed knob. The grab area is the full row height, so it
// stays easy to hit even though it looks slim.
Item {
  id: root

  property color color: Commons.Color.foreground
  property real value: 100
  property real minimum: 0
  property real maximum: 100
  property real step: 1
  property bool integer: true
  property bool dragging: false
  property real liveValue: value

  signal moved(real value)
  signal released(real value)
  signal rightClicked()

  implicitWidth: Style.space(120)
  implicitHeight: Style.space(18)

  readonly property real range: Math.max(0.0001, maximum - minimum)
  readonly property real progress: Math.max(0, Math.min(1, (liveValue - minimum) / range))
  readonly property real knob: Style.space(9)
  readonly property bool hot: mouseArea.containsMouse || dragging

  onValueChanged: if (!dragging) liveValue = value

  function snap(raw) {
    var next = integer ? Math.round(raw) : raw
    var stride = Math.max(1, step)
    if (stride > 1) next = Math.round(next / stride) * stride
    return Math.max(minimum, Math.min(maximum, next))
  }

  Item {
    id: track
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.leftMargin: root.knob / 2
    anchors.rightMargin: root.knob / 2
    height: 2

    Rectangle { anchors.fill: parent; radius: 1; color: root.color; opacity: 0.18 }
    // Glow under the lit part, then the lit line itself.
    Rectangle {
      width: Math.max(0, parent.width * root.progress)
      height: 6
      anchors.verticalCenter: parent.verticalCenter
      radius: 3
      color: root.color
      opacity: root.hot ? 0.28 : 0.16
    }
    Rectangle {
      width: Math.max(0, parent.width * root.progress)
      height: parent.height
      radius: 1
      color: root.color
    }
  }

  Rectangle {
    width: root.knob
    height: root.knob
    radius: width / 2
    color: "#0a0a0b"
    border.color: root.color
    border.width: 2
    anchors.verticalCenter: parent.verticalCenter
    x: track.x + track.width * root.progress - width / 2
    scale: root.hot ? 1.15 : 1
    Rectangle {
      anchors.centerIn: parent
      width: parent.width * 2.2
      height: width
      radius: width / 2
      color: root.color
      opacity: root.hot ? 0.18 : 0
      z: -1
    }
  }

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    preventStealing: true

    function valueFromX(x) {
      var local = Math.max(0, Math.min(track.width, x - track.x))
      return root.snap(root.minimum + local / Math.max(1, track.width) * root.range)
    }

    onPressed: function(mouse) {
      if (mouse.button !== Qt.LeftButton) return
      root.dragging = true
      root.liveValue = valueFromX(mouse.x)
      root.moved(root.liveValue)
    }
    onPositionChanged: function(mouse) {
      if (!root.dragging) return
      root.liveValue = valueFromX(mouse.x)
      root.moved(root.liveValue)
    }
    onReleased: function(mouse) {
      if (mouse.button !== Qt.LeftButton) return
      root.dragging = false
      root.released(root.liveValue)
    }
    onClicked: function(mouse) { if (mouse.button === Qt.RightButton) root.rightClicked() }
    onWheel: function(wheel) {
      if (wheel.angleDelta.y === 0) return
      root.liveValue = root.snap(root.liveValue + (wheel.angleDelta.y > 0 ? root.step : -root.step))
      root.moved(root.liveValue)
      root.released(root.liveValue)
      wheel.accepted = true
    }
  }
}
