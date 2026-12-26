// The decided media art surface (entry `media-art`) as a real component: concentric `r6` rounded cover with a built-in flat borderless `softIconWell` + muted outlined `UiIcon` fallback when empty or loading.
import QtQuick
import QtQuick.Effects

Rectangle {
    id: art

    required property var theme
    property string source: ""
    property string fallbackIcon: "music_note"
    property int fallbackSize: Math.min(20, Math.max(10, Math.round(Math.min(width, height) * 0.42)))
    property real artRadius: 6
    // False when the owner draws its own preview underneath (a gradient, a hero placeholder): nothing is drawn until the image is ready.
    property bool placeholder: true
    readonly property bool ready: img.status === Image.Ready
    readonly property int decodeEdge: Math.max(
        1,
        Math.ceil(Math.max(width, height) * Math.max(1, Screen.devicePixelRatio || 1))
    )
    readonly property real maskScale: 2 * Math.max(1, Screen.devicePixelRatio || 1)

    implicitWidth: 48
    implicitHeight: 48
    width: 48
    height: 48
    radius: artRadius
    color: placeholder ? theme.softIconWell : "transparent"
    clip: true

    UiIcon {
        anchors.centerIn: parent
        visible: art.placeholder && !art.ready
        theme: art.theme
        name: art.fallbackIcon
        size: art.fallbackSize
        color: art.theme.fgMuted
    }

    Image {
        id: img
        anchors.fill: parent
        source: art.width > 0 && art.height > 0 ? art.source : ""
        sourceSize: Qt.size(art.decodeEdge, art.decodeEdge)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        visible: false
    }

    Item {
        id: maskItem
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(Math.max(1, Math.ceil(art.width * art.maskScale)),
                                   Math.max(1, Math.ceil(art.height * art.maskScale)))
        visible: false
        Rectangle {
            anchors.fill: parent
            radius: art.artRadius
            color: "white"
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: img
        visible: art.ready
        maskEnabled: true
        maskSource: maskItem
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }
}
