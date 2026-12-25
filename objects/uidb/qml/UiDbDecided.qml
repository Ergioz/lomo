// UI database › the list of what is decided, generated from the entry files (`status = "adopted"` or `"draft"` in `objects/uidb/data/entries/<tier>/*.md`): there is no hand-written copy to keep in step.
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

Item {
    id: decided

    readonly property var chrome: UiDbState.chrome
    // entry path -> { name, status, tier }
    property var infos: ({})
    readonly property string adopted: names("adopted")
    readonly property string drafts: names("draft")

    function names(status) {
        const rows = Object.values(infos).filter(i => i.status === status);
        rows.sort((a, b) => a.tierIndex - b.tierIndex || a.name.localeCompare(b.name));
        return rows.map(i => i.name).join(", ");
    }

    width: 860
    height: txt.implicitHeight

    Text {
        id: txt
        width: parent.width
        color: decided.chrome.fgMuted
        font.family: decided.chrome.uiFontFamily
        font.pixelSize: 12
        wrapMode: Text.WordWrap
        text: "Decided so far (adopted entries, read from the Components files): " + (decided.adopted || "nothing") + "."
            + (decided.drafts !== "" ? " Draft: " + decided.drafts + "." : "")
    }

    Repeater {
        model: UiDbState.tiers
        Item {
            id: tier
            required property var modelData
            required property int index
            visible: false
            FolderListModel {
                id: models
                folder: "file://" + Quickshell.shellPath("uidb/data/entries/" + tier.modelData.id)
                nameFilters: ["*.md"]
                showDirs: false
            }
            Repeater {
                model: models
                Item {
                    id: row
                    required property string filePath
                    FileView {
                        path: row.filePath
                        blockLoading: true
                        watchChanges: true
                        onFileChanged: reload()
                        onLoaded: {
                            const m = UiDbParse.parse(text()).meta;
                            const next = Object.assign({}, decided.infos);
                            next[path] = { name: m.name || m.id || "", status: m.status || "", tierIndex: tier.index };
                            decided.infos = next;
                        }
                    }
                }
            }
        }
    }
}
