// The text and icon sizes of the notch, read from `objects/theme/data/metrics.json` (linked as `~/.config/lomo/metrics.json`),
// so one file sets them for the notch, the terminal and Obsidian (`lomo-ctl theme apply` writes the same numbers
// into those two). Edit the JSON, not the widgets: the file is watched and the notch repaints at once. The defaults
// below equal the shipped file, so a missing file changes nothing.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: metrics

    readonly property string path: Quickshell.env("LOMO_METRICS_FILE")
        || ((Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/lomo/metrics.json")

    // Height of `NotchPanelHeader` (entry `panel-header`): panels add it to their `preferredHeight`.
    readonly property int panelHeaderHeight: 42

    // Text roles (px): panel title, row / button / tab text, secondary line, details and section labels, text fields.
    readonly property int fontTitle: file.adapter.text.title
    readonly property int fontBody: file.adapter.text.body
    readonly property int fontCaption: file.adapter.text.caption
    readonly property int fontMicro: file.adapter.text.micro
    readonly property int fontField: file.adapter.text.field

    // Icon roles (px): header buttons, header tabs, tiles / rows / fields, buttons, segments, pills, icon bar.
    readonly property int iconLarge: file.adapter.icon.large
    readonly property int iconTab: file.adapter.icon.tab
    readonly property int iconMedium: file.adapter.icon.medium
    readonly property int iconButton: file.adapter.icon.button
    readonly property int iconSmall: file.adapter.icon.small
    readonly property int iconTiny: file.adapter.icon.tiny
    readonly property int iconBar: file.adapter.icon.bar
    readonly property int iconBarActive: file.adapter.icon.barActive

    FileView {
        id: file
        path: metrics.path
        // A missing file is fine (a fresh machine before the first switch): the defaults apply.
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        adapter: JsonAdapter {
            property JsonObject text: JsonObject {
                property int title: 14
                property int body: 11
                property int caption: 10
                property int micro: 9
                property int field: 12
            }
            property JsonObject icon: JsonObject {
                property int large: 16
                property int tab: 15
                property int medium: 14
                property int button: 13
                property int small: 12
                property int tiny: 11
                property int bar: 18
                property int barActive: 20
            }
        }
    }
}
