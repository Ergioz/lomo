// UI database › Components tab: one block per element, grouped by tier, read from `objects/uidb/data/entries/<tier>/*.md`.
// Empty at first on purpose: an element appears here only after it was prototyped and the user chose it. `LOMO_UIDB_JUMP=<id>` scrolls to a block.
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell

Flickable {
    id: flick

    property var counts: ({})
    readonly property int total: Object.values(counts).reduce((a, b) => a + b, 0)
    readonly property var chrome: UiDbState.chrome

    // The block heights settle after the models fill and the entries load: keep scrolling to the block every 400 ms for about 6 s (a single early jump landed on the wrong place or nowhere).
    Timer {
        id: jumpTimer
        property int tries: 0
        interval: 400
        repeat: true
        onTriggered: { flick.jumpTo(UiDbState.jump); if (++tries >= 15) stop(); }
    }
    // `LOMO_UIDB_SCROLL=<px>` opens the tab scrolled down when no entry id is asked.
    Component.onCompleted: { if (UiDbState.jump !== "") jumpTimer.start(); else contentY = Number(Quickshell.env("LOMO_UIDB_SCROLL")) || 0; }

    contentHeight: col.height + 60
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    // Scroll so the block with this entry id is at the top (waits one tick for the models to fill).
    function jumpTo(id) {
        for (let t = 0; t < tiers.count; t++) {
            const tier = tiers.itemAt(t);
            const hit = tier ? tier.find(id) : null;
            if (hit) { contentY = Math.max(0, Math.min(contentHeight - height, col.y + tier.y + hit.y - 12)); return; }
        }
    }

    Column {
        id: col
        x: 24
        y: 12
        spacing: 24

        Text {
            visible: flick.total === 0
            width: 860
            text: "No element yet. The database grows one element at a time: prototype it in the Prototypes tab, pick a candidate, and its entry (objects/uidb/data/entries/<tier>/<id>.md) shows up here."
            color: flick.chrome.fgMuted
            font.family: flick.chrome.uiFontFamily
            font.pixelSize: 13
            wrapMode: Text.WordWrap
        }

        Repeater {
            id: tiers
            model: UiDbState.tiers

            Column {
                id: tier
                required property var modelData
                visible: models.count > 0
                spacing: 6

                function find(id) {
                    for (let i = 0; i < rep.count; i++) if (rep.itemAt(i) && rep.itemAt(i).meta.id === id) return rep.itemAt(i);
                    return null;
                }

                FolderListModel {
                    id: models
                    folder: "file://" + Quickshell.shellPath("uidb/data/entries/" + tier.modelData.id)
                    nameFilters: ["*.md"]
                    showDirs: false
                    onCountChanged: {
                        flick.counts[tier.modelData.id] = count;
                        flick.counts = Object.assign({}, flick.counts);
                        if (UiDbState.jump !== "" && !jumpTimer.running) jumpTimer.start();
                    }
                }

                Row {
                    spacing: 8
                    Text {
                        text: tier.modelData.title
                        color: flick.chrome.fg
                        font.family: flick.chrome.uiFontFamily
                        font.pixelSize: 20
                        font.weight: Font.Bold
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: tier.modelData.note
                        color: flick.chrome.fgMuted
                        font.family: flick.chrome.uiFontFamily
                        font.pixelSize: 12
                    }
                }

                Repeater {
                    id: rep
                    model: models
                    UiDbBlock {
                        required property string filePath
                        path: filePath
                    }
                }
            }
        }
    }
}
