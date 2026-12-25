// Shared state of the UI kit gallery: the preview theme and polarity, the page
// options and the smoke-test flags. `UiKitGallery.qml` and the pages read and
// write it. Nothing here reads the system: the three themes are fixed sample
// palettes (colours only, no wallpaper files), so the gallery costs nothing to
// keep open.
pragma Singleton
import QtQuick
import Quickshell
import "../../uikit/qml"

QtObject {
    id: ui

    // ---- Preview themes: three fixed palettes with a gradient "wallpaper" ----
    readonly property var themes: [
        {
            id: "ocean", name: "Ocean", wallpaper: ["#0b2447", "#19597a", "#6fb7c9"],
            dark: { bg: "#000000", surface: "#0a1218", surfaceHigh: "#12202b", fg: "#e8f1f8", fgMuted: "#93a8b8", accent: "#7cc4ff", accentFg: "#04202f",
                secondary: "#5eead4", secondaryFg: "#042f2a", border: "#23384a", borderMuted: "#16242f", error: "#ff8a80", errorFg: "#2b0a07" },
            light: { bg: "#ffffff", surface: "#eef4f8", surfaceHigh: "#e1ebf2", fg: "#0e1c27", fgMuted: "#4d6273", accent: "#0b6bcb", accentFg: "#ffffff",
                secondary: "#0f766e", secondaryFg: "#ffffff", border: "#c3d3df", borderMuted: "#d9e4ec", error: "#b3261e", errorFg: "#ffffff" }
        },
        {
            id: "ember", name: "Ember", wallpaper: ["#3b0d0d", "#a0431a", "#f2a65a"],
            dark: { bg: "#000000", surface: "#17100b", surfaceHigh: "#241912", fg: "#f7ece3", fgMuted: "#b5a091", accent: "#ffb26b", accentFg: "#2b1500",
                secondary: "#ff7a7a", secondaryFg: "#2b0707", border: "#43301f", borderMuted: "#2c1f14", error: "#ff8a80", errorFg: "#2b0a07" },
            light: { bg: "#ffffff", surface: "#f8efe8", surfaceHigh: "#f0e1d5", fg: "#25160b", fgMuted: "#7a6250", accent: "#b45309", accentFg: "#ffffff",
                secondary: "#b91c1c", secondaryFg: "#ffffff", border: "#e0cbb8", borderMuted: "#ecdccd", error: "#b3261e", errorFg: "#ffffff" }
        },
        {
            id: "forest", name: "Forest", wallpaper: ["#0d2b1a", "#2f6b3a", "#b7d98b"],
            dark: { bg: "#000000", surface: "#0b140c", surfaceHigh: "#142115", fg: "#e9f5e8", fgMuted: "#9ab59b", accent: "#8fe388", accentFg: "#0a2a0b",
                secondary: "#c3e88d", secondaryFg: "#1c2a05", border: "#273b28", borderMuted: "#192a1a", error: "#ff8a80", errorFg: "#2b0a07" },
            light: { bg: "#ffffff", surface: "#eef5ee", surfaceHigh: "#e0ece0", fg: "#0f1d10", fgMuted: "#52695a", accent: "#2e7d32", accentFg: "#ffffff",
                secondary: "#65832a", secondaryFg: "#ffffff", border: "#c4d8c5", borderMuted: "#d7e5d8", error: "#b3261e", errorFg: "#ffffff" }
        },
        {
            // Saved with the Monochrome scheme over a colourful wallpaper: the Studio
            // scheme tiles must stay coloured (they preview from `colors[2..]`).
            id: "mono", name: "Mono", scheme: "monochrome", wallpaper: ["#7a1f5c", "#d4572b", "#f3c969"],
            // A real file, so the Studio carousel has a wallpaper to preview schemes from.
            wallpaperFile: Quickshell.shellPath("../home/assets/wallpapers/scuro-1.jpg"),
            dark: { bg: "#000000", surface: "#101010", surfaceHigh: "#1a1a1a", fg: "#ececec", fgMuted: "#9a9a9a", accent: "#c8c8c8", accentFg: "#1a1a1a",
                secondary: "#a6a6a6", secondaryFg: "#1a1a1a", border: "#333333", borderMuted: "#222222", error: "#ff8a80", errorFg: "#2b0a07" },
            light: { bg: "#ffffff", surface: "#f2f2f2", surfaceHigh: "#e6e6e6", fg: "#161616", fgMuted: "#5c5c5c", accent: "#3a3a3a", accentFg: "#ffffff",
                secondary: "#666666", secondaryFg: "#ffffff", border: "#cccccc", borderMuted: "#dddddd", error: "#b3261e", errorFg: "#ffffff" }
        }
    ]

    property string themeId: Quickshell.env("LOMO_GALLERY_PALETTE") || "ocean"
    property bool light: Quickshell.env("LOMO_GALLERY_POLARITY") === "light"
    readonly property var theme: {
        for (let i = 0; i < themes.length; i++) if (themes[i].id === themeId) return themes[i];
        return themes[0];
    }
    // Source themes in the shape `NotchTheme.sourceTheme` expects.
    readonly property var darkSrc: Object.assign({ name: theme.id, mode: "dark" }, theme.dark)
    readonly property var lightSrc: Object.assign({ name: theme.id, mode: "light" }, theme.light)
    readonly property var activeSrc: light ? lightSrc : darkSrc

    // `themeList` reply entries (what the Theme panel lists).
    readonly property var palettes: themes.filter(t => !bare || !t.wallpaperFile).map(t => ({
        id: t.id, name: t.name, scheme: t.scheme || "tonal-spot", sourceColorIndex: 0, contrast: 0,
        lightScheme: t.scheme || "tonal-spot", lightSourceColorIndex: 0, lightContrast: 0, wallpaperPath: t.wallpaperFile || "",
        // colors[0..1] are the scheme's output, colors[2..] come from the wallpaper (as in `lomo-ctl theme list`).
        dark: { bg: t.dark.bg, accent: t.dark.accent, secondary: t.dark.secondary, colors: [t.dark.accent, t.dark.secondary].concat(t.wallpaper) },
        light: { bg: t.light.bg, accent: t.light.accent, secondary: t.light.secondary, colors: [t.light.accent, t.light.secondary].concat(t.wallpaper) }
    }))

    // ---- The page itself follows the SYSTEM theme (the Active Theme file the
    // desktop uses); only previews and samples take the theme above. ----
    property var systemSrc: ({})
    readonly property var chrome: NotchTheme {
        sourceTheme: ui.systemSrc
        withAlpha: ui.withAlpha
    }

    // Side menu of the Panels and Components pages.
    property bool sidebarOpen: true
    // Components page: selected category (index into `UiKitComponents.categories`).
    property int category: ({ foundations: 0, controls: 1, data: 2 })[Quickshell.env("LOMO_GALLERY_CATEGORY")] || 0
    // Panels page: title of the state to open first (substring match).
    property string initialJump: Quickshell.env("LOMO_GALLERY_JUMP") || ""
    // Keys for the jumped-to panel (comma separated) and the file its cropped capture goes to.
    readonly property var keys: (Quickshell.env("LOMO_GALLERY_KEYS") || "").split(",").filter(k => k !== "")
    readonly property string shotPath: Quickshell.env("LOMO_GALLERY_SHOT") || ""

    // Only the screen preview, at the window's size (`lomo-showcase`).
    readonly property bool bare: Quickshell.env("LOMO_GALLERY_BARE") === "1"

    // `gallery-smoke`: walk every page and state, then quit.
    readonly property bool smoke: Quickshell.env("LOMO_GALLERY_SMOKE") === "1"
    property bool panelsDone: false

    function withAlpha(hex, alpha) {
        const c = Qt.color(hex);
        return Qt.rgba(c.r, c.g, c.b, alpha);
    }
}
