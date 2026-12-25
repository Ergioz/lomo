// The decided dialog window container (entry `dialog`) as a real component: Window root geometry (`radius: 16`, `pad: 8`, `spacing: 6`), inner `softCard` body (`radius: 8`, `pad: 4`), and trailing-aligned dense `UiButton` footer actions.
import QtQuick

Rectangle {
    id: dialog

    required property var theme
    property string title: ""
    property string body: ""
    property string cancelText: "Cancel"
    property string confirmText: "Confirm"
    property bool confirmDanger: false
    property bool showCancel: true
    property bool showConfirm: true
    default property alias content: customContent.data

    signal cancelled()
    signal confirmed()

    implicitWidth: 292
    implicitHeight: col.implicitHeight + 16
    radius: 16
    color: theme.bg

    Column {
        id: col
        x: 8
        y: 8
        width: parent.width - 16
        spacing: 6

        Item {
            visible: dialog.title !== ""
            width: parent.width
            height: titleText.implicitHeight + 2
            Text {
                id: titleText
                x: 4
                text: dialog.title
                color: dialog.theme.fg
                font.family: dialog.theme.uiFontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
        }

        Rectangle {
            width: parent.width
            implicitHeight: (dialog.body !== "" ? bodyText.implicitHeight : 0)
                            + (customContent.children.length > 0 ? customContent.implicitHeight : 0)
                            + (dialog.body !== "" && customContent.children.length > 0 ? 6 : 0)
                            + 16
            radius: 8
            color: dialog.theme.softCard

            Column {
                x: 8
                y: 8
                width: parent.width - 16
                spacing: 6

                Text {
                    id: bodyText
                    visible: dialog.body !== ""
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: dialog.body
                    color: dialog.theme.fgMuted
                    font.family: dialog.theme.uiFontFamily
                    font.pixelSize: 11
                }

                Column {
                    id: customContent
                    width: parent.width
                    spacing: 4
                }
            }
        }

        Item {
            visible: dialog.showCancel || dialog.showConfirm
            width: parent.width
            height: btnRow.implicitHeight

            Row {
                id: btnRow
                anchors.right: parent.right
                spacing: 6

                UiButton {
                    visible: dialog.showCancel
                    theme: dialog.theme
                    text: dialog.cancelText
                    dense: true
                    onClicked: dialog.cancelled()
                }

                UiButton {
                    visible: dialog.showConfirm
                    theme: dialog.theme
                    text: dialog.confirmText
                    danger: dialog.confirmDanger
                    dense: true
                    onClicked: dialog.confirmed()
                }
            }
        }
    }
}
