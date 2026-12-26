// Specimen of the slider entry: the real component `UiSlider` inside a notch `softCard` (normal, low, muted).
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "softCard"

    implicitWidth: 292
    implicitHeight: col.implicitHeight + 12

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: root.theme.softCard

        Column {
            id: col
            x: 6
            y: 6
            width: parent.width - 12
            spacing: 8

            UiSlider {
                width: parent.width
                theme: root.theme
                icon: "volume_up"
                label: "Volume"
                value: 0.68
                canMute: true
            }

            UiSlider {
                width: parent.width
                theme: root.theme
                icon: "light_mode"
                label: "Brightness"
                value: 0.34
            }

            UiSlider {
                width: parent.width
                theme: root.theme
                icon: "light_mode"
                label: "Temperature"
                value: 0.39
                valueText: Math.round((2400 + clamped * 3600) / 100) * 100 + "K"
                minLabel: "2400K Warm"
                maxLabel: "6000K Daylight"
            }

            UiSlider {
                width: parent.width
                theme: root.theme
                icon: "mic_off"
                label: "Microphone"
                value: 0.5
                muted: true
                canMute: true
            }
        }
    }
}
