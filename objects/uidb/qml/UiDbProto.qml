// UI database › one open prototype: a question and its candidates as real QML, read from a file in `objects/uidb/data/prototypes/<id>.md` (the format is described in UiDbParse.qml).
// The candidates draw the specimen `qml/prototypes/<specimen>.qml` with their props; to open a question add the file, to close it delete the file (and its specimen).
import QtQuick
import Quickshell.Io

Rectangle {
    id: proto

    required property string path
    property string raw: ""
    readonly property var p: UiDbParse.prototype(raw)
    readonly property var chrome: UiDbState.chrome

    width: 1130
    height: inner.height + 32
    radius: 16
    color: chrome.softCard

    FileView {
        path: proto.path
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: proto.raw = text()
    }

    component Note: Text {
        width: 860
        color: proto.chrome.fgMuted
        font.family: proto.chrome.uiFontFamily
        font.pixelSize: 12
        wrapMode: Text.WordWrap
    }

    Column {
        id: inner
        x: 16
        y: 16
        width: parent.width - 32
        spacing: 12
        Row {
            spacing: 8
            Text {
                text: proto.p.meta.title || ""
                color: proto.chrome.fg
                font.family: proto.chrome.uiFontFamily
                font.pixelSize: 17
                font.weight: Font.Bold
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "open"
                color: proto.chrome.accent
                font.family: proto.chrome.uiFontFamily
                font.pixelSize: 10
                font.weight: Font.DemiBold
            }
        }
        Note { width: parent.width; text: proto.p.question }
        Note { width: parent.width; visible: !!proto.p.meta.from; text: "Comes from: " + (proto.p.meta.from || ""); font.pixelSize: 11 }
        Flow {
            width: parent.width
            spacing: 12
            Repeater {
                model: proto.p.candidates
                Column {
                    required property var modelData
                    spacing: 6
                    Text {
                        text: modelData.label
                        color: proto.chrome.fg
                        font.family: proto.chrome.uiFontFamily
                        font.pixelSize: 12
                        font.weight: Font.Bold
                    }
                    UiDbSurface {
                        specimen: "prototypes/" + (proto.p.meta.specimen || "")
                        props: modelData.props || ({})
                    }
                    Note { width: 264; text: modelData.note; font.pixelSize: 11 }
                }
            }
        }
    }
}
