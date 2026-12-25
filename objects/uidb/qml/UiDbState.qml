// Shared state of the UI database window: the sample theme and polarity the elements are drawn in, the tier list and the page options.
// The window chrome follows the system theme (`chrome`); only the specimens take the sample theme. Nothing here reads anything else from the system.
pragma Singleton
import QtQuick
import Quickshell
import "../../uikit/qml"

QtObject {
    id: db

    // The tiers, in reading order: each is a folder of entries under `objects/uidb/data/entries/`.
    readonly property var tiers: [
        { id: "foundations", title: "Foundations", note: "values every other element is made of" },
        { id: "atoms", title: "Atoms", note: "the smallest things that can be named" },
        { id: "controls", title: "Controls", note: "what the user operates" },
        { id: "containers", title: "Containers", note: "what holds and groups other elements" },
        { id: "patterns", title: "Patterns", note: "how elements are laid out together" }
    ]

    // Three fixed sample themes (colours only), so the window costs nothing to keep open.
    readonly property var themes: [
        { id: "ocean", name: "Ocean",
            dark: { bg: "#000000", surface: "#0a1218", surfaceHigh: "#12202b", fg: "#e8f1f8", fgMuted: "#93a8b8", accent: "#7cc4ff", accentFg: "#04202f",
                secondary: "#5eead4", secondaryFg: "#042f2a", border: "#23384a", borderMuted: "#16242f", error: "#ff8a80", errorFg: "#2b0a07" },
            light: { bg: "#ffffff", surface: "#eef4f8", surfaceHigh: "#e1ebf2", fg: "#0e1c27", fgMuted: "#4d6273", accent: "#0b6bcb", accentFg: "#ffffff",
                secondary: "#0f766e", secondaryFg: "#ffffff", border: "#c3d3df", borderMuted: "#d9e4ec", error: "#b3261e", errorFg: "#ffffff" } },
        { id: "ember", name: "Ember",
            dark: { bg: "#000000", surface: "#17100b", surfaceHigh: "#241912", fg: "#f7ece3", fgMuted: "#b5a091", accent: "#ffb26b", accentFg: "#2b1500",
                secondary: "#ff7a7a", secondaryFg: "#2b0707", border: "#43301f", borderMuted: "#2c1f14", error: "#ff8a80", errorFg: "#2b0a07" },
            light: { bg: "#ffffff", surface: "#f8efe8", surfaceHigh: "#f0e1d5", fg: "#25160b", fgMuted: "#7a6250", accent: "#b45309", accentFg: "#ffffff",
                secondary: "#b91c1c", secondaryFg: "#ffffff", border: "#e0cbb8", borderMuted: "#ecdccd", error: "#b3261e", errorFg: "#ffffff" } },
        { id: "forest", name: "Forest",
            dark: { bg: "#000000", surface: "#0b140c", surfaceHigh: "#142115", fg: "#e9f5e8", fgMuted: "#9ab59b", accent: "#8fe388", accentFg: "#0a2a0b",
                secondary: "#c3e88d", secondaryFg: "#1c2a05", border: "#273b28", borderMuted: "#192a1a", error: "#ff8a80", errorFg: "#2b0a07" },
            light: { bg: "#ffffff", surface: "#eef5ee", surfaceHigh: "#e0ece0", fg: "#0f1d10", fgMuted: "#52695a", accent: "#2e7d32", accentFg: "#ffffff",
                secondary: "#65832a", secondaryFg: "#ffffff", border: "#c4d8c5", borderMuted: "#d7e5d8", error: "#b3261e", errorFg: "#ffffff" } }
    ]

    property string themeId: Quickshell.env("LOMO_UIDB_PALETTE") || "ocean"
    property bool light: Quickshell.env("LOMO_UIDB_POLARITY") === "light"
    readonly property var theme: {
        for (let i = 0; i < themes.length; i++) if (themes[i].id === themeId) return themes[i];
        return themes[0];
    }
    readonly property var activeSrc: Object.assign({ name: theme.id, mode: light ? "light" : "dark" }, light ? theme.light : theme.dark)

    // Window chrome: the SYSTEM theme (set by `UiDb.qml` from the desktop's Active Theme file).
    // "Measures" in the top bar of the Prototypes tab: prototypes paint their paddings and gaps when it is on.
    property bool measures: Quickshell.env("LOMO_UIDB_MEASURES") === "1"

    // Loading of the specimens on screen: how many surfaces asked for one, how many finished (loaded or failed) and how many failed. `UiDb.qml` logs UIDB-READY from these.
    property int specTotal: 0
    property int specDone: 0
    property int specFailed: 0

    property var systemSrc: ({})
    readonly property var chrome: NotchTheme {
        sourceTheme: db.systemSrc
        withAlpha: db.withAlpha
    }

    // Tab and deep link, from the launcher (`lomo uidb window open ...`).
    property int tab: Quickshell.env("LOMO_UIDB_TAB") === "prototypes" ? 1 : 0
    property string jump: Quickshell.env("LOMO_UIDB_JUMP") || ""

    function withAlpha(hex, alpha) {
        const c = Qt.color(hex);
        return Qt.rgba(c.r, c.g, c.b, alpha);
    }
}
