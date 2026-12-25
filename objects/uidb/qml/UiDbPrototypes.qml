// UI database › Prototypes tab: the queue of elements still to style (found while auditing apps, from `objects/uidb/data/backlog.md`)
// and the open questions (files in `objects/uidb/data/prototypes/`), each one as real QML candidates side by side. Pick one, the entry moves to Components, the prototype file and its specimen are deleted.
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

Flickable {
    id: flick

    readonly property var chrome: UiDbState.chrome
    property var queue: []

    contentHeight: col.height + 60
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    // `LOMO_UIDB_SCROLL=<px>` opens the tab scrolled down, so a capture can reach a prototype below the fold.
    Component.onCompleted: contentY = Number(Quickshell.env("LOMO_UIDB_SCROLL")) || 0

    FileView {
        path: Quickshell.shellPath("uidb/data/backlog.md")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: flick.queue = UiDbParse.backlog(text())
    }

    component Title: Text {
        color: flick.chrome.fg
        font.family: flick.chrome.uiFontFamily
        font.pixelSize: 20
        font.weight: Font.Bold
    }
    component Note: Text {
        width: 860
        color: flick.chrome.fgMuted
        font.family: flick.chrome.uiFontFamily
        font.pixelSize: 12
        wrapMode: Text.WordWrap
    }


    Column {
        id: col
        x: 24
        y: 12
        spacing: 16

        Title { text: "Prototypes" }
        Note { text: "Each prototype is a question with real candidates, shown in context (a small window), not isolated. Choose one: the winner becomes an entry in Components and the others are deleted." }
        Note { visible: protoModel.count === 0; text: "No open prototype: the next questions are in the queue below." }

        // Open questions are files in `objects/uidb/data/prototypes/` (`UiDbProto.qml` draws one). `UiDbNestZoom.qml` (a magnified nest with the corner gap measured) is available to any prototype.
        Repeater {
            model: FolderListModel {
                id: protoModel
                folder: "file://" + Quickshell.shellPath("uidb/data/prototypes")
                nameFilters: ["*.md"]
                showDirs: false
            }
            UiDbProto {
                required property string filePath
                path: filePath
            }
        }

        UiDbDecided {}

        Item { width: 1; height: 12 }
        Title { text: "Queue" }
        Note { text: "Elements found while auditing apps that the database does not describe yet. Add a line to objects/uidb/data/backlog.md as: - name (where it was found): what is open; it leaves the queue when it becomes a prototype above." }

        Column {
            spacing: 4
            Repeater {
                model: flick.queue
                Rectangle {
                    required property var modelData
                    width: 860
                    height: Math.max(30, qn.implicitHeight + 16)
                    radius: 4
                    color: flick.chrome.softCard
                    Text {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 180
                        text: modelData.name
                        color: flick.chrome.fg
                        font.family: flick.chrome.uiFontFamily
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                    }
                    Text {
                        x: 200
                        anchors.verticalCenter: parent.verticalCenter
                        width: 130
                        text: modelData.source
                        color: flick.chrome.fgMuted
                        font.family: flick.chrome.uiFontFamily
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                    Text {
                        id: qn
                        x: 340
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 352
                        text: modelData.note
                        color: flick.chrome.fgMuted
                        font.family: flick.chrome.uiFontFamily
                        font.pixelSize: 11
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
