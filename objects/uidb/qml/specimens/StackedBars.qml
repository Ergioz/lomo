// Specimen of the stacked-bar entry: the real component `UiStackedBar` twice in a card: the four items of the Storage bar with its free space, and the RAM bar with a free rest.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "softCard"

    implicitWidth: 264
    implicitHeight: col.height + 24
    radius: 12
    color: theme.softCard

    Column {
        id: col
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 16

        UiStackedBar {
            theme: spec.theme
            segments: [
                { name: "Documents", size: "98 GB", frac: 0.46 },
                { name: "Videos", size: "47 GB", frac: 0.22 },
                { name: "Pictures", size: "30 GB", frac: 0.14 },
                { name: "Other", size: "17 GB", frac: 0.08 },
                { name: "Free", size: "320 GB", frac: 0.10, free: true }
            ]
        }
        UiStackedBar {
            theme: spec.theme
            columns: 3
            segments: [
                { name: "App", size: "", frac: 0.38 },
                { name: "Cache", size: "", frac: 0.24 },
                { name: "Free", size: "", frac: 0.38, free: true }
            ]
        }
    }
}
