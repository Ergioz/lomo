// The decided detail page (entry `detail-page`) as a real component: what a drillable list row opens, replacing the list. A 26 high title line in accent, a 50 high summary section, a section of `UiListRow`s (the owner adds them), and two buttons of equal width at the bottom (the main action and a danger one that arms first); blocks 6 apart. Back is the shared panel header (the same path as Esc), never a button of the page.
import QtQuick

Column {
    id: page

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    // The title line, e.g. "MX Keys · Details".
    property string title: ""
    // The summary card: a small accent tag over one muted line.
    property string summaryTag: ""
    property string summaryLine: ""
    // The two bottom buttons; the danger one arms first (the owner sets `dangerArmed`).
    property string primaryText: ""
    property string dangerText: ""
    property bool dangerArmed: false
    // The rows of the card, `UiListRow`s added by the owner.
    default property alias rows: rowsCol.data

    signal primaryClicked()
    signal dangerClicked()
    // The pointer left the danger button: the owner cancels a pointer-armed action.
    signal dangerLeft()

    width: parent ? parent.width : 264
    spacing: 6

    Item {
        width: parent.width
        height: 26
        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            text: page.title
            elide: Text.ElideRight
            color: page.theme.accent
            font.family: page.theme.uiFontFamily
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }
    }

    Rectangle {
        width: parent.width
        height: 50
        radius: 6
        color: page.theme.sectionFill
        readonly property bool uiSection: true
        Column {
            anchors.fill: parent
            anchors.margins: 8
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 3
            Text {
                width: parent.width
                text: page.summaryTag
                elide: Text.ElideRight
                color: page.theme.accent
                font.family: page.theme.uiFontFamily
                font.pixelSize: 10
                font.weight: Font.Bold
            }
            Text {
                width: parent.width
                text: page.summaryLine
                elide: Text.ElideRight
                color: page.theme.fgMuted
                font.family: page.theme.uiFontFamily
                font.pixelSize: 10
            }
        }
    }

    Rectangle {
        width: parent.width
        height: rowsCol.height + 12
        radius: 6
        color: page.theme.sectionFill
        readonly property bool uiSection: true
        Column {
            id: rowsCol
            x: 6
            y: 6
            width: parent.width - 12
        }
    }

    Row {
        width: parent.width
        spacing: 8
        UiButton {
            width: page.dangerText === "" ? parent.width : (parent.width - 8) / 2
            theme: page.theme
            dense: false
            main: true
            text: page.primaryText
            onClicked: page.primaryClicked()
        }
        UiButton {
            width: (parent.width - 8) / 2
            theme: page.theme
            dense: false
            danger: true
            armed: page.dangerArmed
            visible: page.dangerText !== ""
            HoverHandler { onHoveredChanged: if (!hovered) page.dangerLeft() }
            icon: "delete"
            text: page.dangerText
            onClicked: page.dangerClicked()
        }
    }
}
