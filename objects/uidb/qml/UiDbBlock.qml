// One element of the UI database: name, id, tier and status; the element itself on its grounds; the description; the rules it follows and imposes; its tokens and a snippet.
// Reads one entry file (`path`); the entry format is described in UiDbParse.js.
import QtQuick
import Quickshell.Io
import "../../uikit/qml/ui"

Rectangle {
    id: blk

    required property string path
    property string raw: ""
    readonly property var entry: UiDbParse.parse(raw)
    readonly property var meta: entry.meta
    readonly property var chrome: UiDbState.chrome

    width: 860
    height: body.height + 32
    radius: 16
    color: chrome.softCard

    FileView {
        path: blk.path
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: blk.raw = text()
    }

    component Chip: Rectangle {
        property alias text: t.text
        height: 22
        width: t.implicitWidth + 14
        radius: 11
        color: blk.chrome.softDeep
        Text {
            id: t
            anchors.centerIn: parent
            color: blk.chrome.fgMuted
            font.family: blk.chrome.uiFontFamily
            font.pixelSize: 10
        }
    }
    component Rules: Column {
        id: rules
        property string title: ""
        property var items: []
        property string empty: ""
        spacing: 6
        UiSectionLabel { theme: blk.chrome; text: rules.title }
        Repeater {
            model: rules.items
            Row {
                required property string modelData
                spacing: 8
                width: rules.width
                Rectangle { y: 6; width: 4; height: 4; radius: 2; color: blk.chrome.accent }
                Text {
                    width: parent.width - 12
                    text: parent.modelData
                    color: blk.chrome.fg
                    font.family: blk.chrome.uiFontFamily
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
            }
        }
        Text {
            visible: rules.items.length === 0
            text: rules.empty
            color: blk.chrome.fgMuted
            font.family: blk.chrome.uiFontFamily
            font.pixelSize: 12
        }
    }

    Column {
        id: body
        x: 16
        y: 16
        width: parent.width - 32
        spacing: 12

        Row {
            spacing: 8
            Text {
                text: blk.meta.name || blk.meta.id || ""
                color: blk.chrome.fg
                font.family: blk.chrome.uiFontFamily
                font.pixelSize: 17
                font.weight: Font.Bold
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: blk.meta.id || ""
                color: blk.chrome.fgMuted
                font.family: "Google Sans Code"
                font.pixelSize: 11
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: (blk.meta.tier || "") + " · " + (blk.meta.status || "")
                color: blk.chrome.fgMuted
                font.family: blk.chrome.uiFontFamily
                font.pixelSize: 10
            }
        }

        Text {
            width: parent.width
            text: blk.entry.description
            color: blk.chrome.fgMuted
            font.family: blk.chrome.uiFontFamily
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }

        // The element, on each ground it can sit on.
        Flow {
            width: parent.width
            spacing: 8
            Repeater {
                model: blk.meta.grounds || ["bg"]
                UiDbSurface {
                    required property string modelData
                    ground: modelData
                    specimen: "specimens/" + (blk.meta.specimen || "")
                }
            }
        }

        Row {
            width: parent.width
            spacing: 24
            Rules { width: (parent.width - 24) / 2; title: "Follows"; items: blk.entry.follows; empty: "Nothing: a foundation." }
            Rules { width: (parent.width - 24) / 2; title: "Imposes"; items: blk.entry.imposes; empty: "No rule written yet." }
        }

        Rules { visible: blk.entry.drift.length > 0; width: parent.width; title: "Known drift in the code"; items: blk.entry.drift }

        Flow {
            width: parent.width
            spacing: 6
            visible: (blk.meta.tokens || []).length > 0
            UiSectionLabel { theme: blk.chrome; text: "Tokens"; height: 22; verticalAlignment: Text.AlignVCenter; rightPadding: 4 }
            Repeater {
                model: blk.meta.tokens || []
                Chip { required property string modelData; text: modelData }
            }
        }

        Rectangle {
            visible: blk.entry.snippet !== ""
            width: parent.width
            height: code.implicitHeight + 24
            radius: 4
            color: blk.chrome.softDeep
            Text {
                id: code
                x: 12
                y: 12
                width: parent.width - 24
                text: blk.entry.snippet
                color: blk.chrome.fg
                font.family: "Google Sans Code"
                font.pixelSize: 11
                wrapMode: Text.WrapAnywhere
            }
        }
    }
}
