// Specimen of the cover-plate entry: the real component `UiCoverPlate` over two drawn covers, a bright one with a short title and a dark one with a title long enough to elide.
import QtQuick
import "../../../uikit/qml/ui"

Column {
    id: spec

    property var theme
    property string ground: "softCard"

    width: 264
    spacing: 8

    Repeater {
        model: [
            { ground: "#f4efe2", mark: "#ffd23f", title: "Paper Harbour", detail: "The Lantern Keepers" },
            { ground: "#14162b", mark: "#e85d75", title: "Midnight Signal Over the Northern Line", detail: "Vera Quill" }
        ]

        Rectangle {
            required property var modelData
            width: spec.width
            height: 96
            radius: 12
            color: modelData.ground

            Rectangle { x: parent.width - 96; y: 12; width: 64; height: 64; radius: 32; color: parent.modelData.mark }

            UiCoverPlate {
                theme: spec.theme
                x: 6
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 6
                maxWidth: parent.width - 12
                title: parent.modelData.title
                detail: parent.modelData.detail
                playing: true
            }
        }
    }
}
