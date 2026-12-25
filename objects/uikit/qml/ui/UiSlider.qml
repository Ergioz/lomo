// The decided slider (entry `slider`) as a real component: 26x26 r6 icon well with 16px `UiIcon`, label + tabular percentage readout, and a flat 10px capsule bar (`softTrack` + flat `accent` fill, no thumb).
import QtQuick

Item {
    id: slider

    required property var theme
    property string icon: "volume_up"
    property string label: ""
    property real value: 0.5
    property bool muted: false
    property bool canMute: false

    signal valueEdited(real newValue)
    signal iconClicked()

    readonly property real clamped: Math.min(1, Math.max(0, value))

    implicitWidth: 280
    implicitHeight: 30
    height: 30
    opacity: enabled ? 1.0 : 0.5

    Rectangle {
        id: well
        x: 2
        width: 26
        height: 26
        radius: 6
        anchors.verticalCenter: parent.verticalCenter
        color: slider.muted ? slider.theme.softDanger
             : (iconMouse.containsMouse && slider.canMute ? slider.theme.softHover : slider.theme.softDeep)

        UiIcon {
            anchors.centerIn: parent
            theme: slider.theme
            name: slider.icon
            size: 16
            color: slider.muted ? slider.theme.danger : slider.theme.fgMuted
        }

        MouseArea {
            id: iconMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: slider.enabled && slider.canMute
            cursorShape: slider.canMute ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: slider.iconClicked()
        }
    }

    Item {
        anchors.left: well.right
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        height: 28

        Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 12

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: slider.label
                color: slider.theme.fgMuted
                font.family: slider.theme.uiFontFamily
                font.pixelSize: 10
                font.weight: Font.DemiBold
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: slider.muted ? "Muted" : Math.round(slider.clamped * 100) + "%"
                color: slider.muted ? slider.theme.danger : slider.theme.fg
                font.family: slider.theme.uiFontFamily
                font.pixelSize: 10
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
            }
        }

        Item {
            id: trackHit
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 14

            Rectangle {
                id: trackBg
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: 10
                radius: 5
                color: slider.theme.softTrack

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: slider.muted ? 0 : parent.width * slider.clamped
                    radius: 5
                    color: slider.theme.accent
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: slider.enabled
                cursorShape: Qt.PointingHandCursor
                function apply(mx) {
                    var next = Math.min(1, Math.max(0, mx / Math.max(1, trackBg.width)));
                    slider.value = next;
                    slider.valueEdited(next);
                }
                onPressed: mouse => apply(mouse.x)
                onPositionChanged: mouse => {
                    if (pressed) apply(mouse.x);
                }
            }
        }
    }
}
