// Specimen of the dialog entry: the real component `UiDialog` on a `softDeep` backdrop so outer corners and `8px` padding read clearly.
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "softDeep"

    implicitWidth: 316
    implicitHeight: dlg.implicitHeight + 24

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: root.theme.softDeep
    }

    UiDialog {
        id: dlg
        anchors.centerIn: parent
        width: 292
        theme: root.theme
        title: "Delete 3 files?"
        body: "These items will be moved to Trash. You can restore them later from the sidebar."
        cancelText: "Cancel"
        confirmText: "Delete"
        confirmDanger: true
    }
}
