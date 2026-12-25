// Rounded album art image masked via MultiEffect, shared between the idle
// notch media slot and the expanded media panel.
import QtQuick
import QtQuick.Effects

Item {
    id: art

    property string source: ""
    property real radius: 4
    readonly property bool ready: img.status === Image.Ready
    readonly property int decodeEdge: Math.max(
        1,
        Math.ceil(Math.max(width, height) * Math.max(1, Screen.devicePixelRatio || 1))
    )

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

    // The mask texture is rendered at 2x the physical size and smoothed: at
    // its default logical size a small mask (16px chip) is resampled and cut by
    // the threshold below, which gave lopsided corners.
    readonly property real maskScale: 2 * Math.max(1, Screen.devicePixelRatio || 1)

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
            radius: art.radius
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
