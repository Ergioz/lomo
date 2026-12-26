// Bento Soft-Fill Theme Studio, Saved Presets & Night/Paper Display Panel.
//
// Three purpose-built views on one page card with a rail for the main tabs
// (`Tab` / `Shift+Tab`), unified Option-1 Bento Outline keyboard focus, and
// full 2D grid navigation matching `IslandBatteryPanel.qml`:
//   0. Themes — Active/previewed theme hero card with Edit [E], external
//      Dark/Light polarity switch + New [N] action bar, and an auto-scrolling
//      rail containing only saved theme configurations.
//   1. Studio — Coverflow wallpaper carousel with simultaneous Dark & Light
//      live color previews, inline rename [R], file & folder import [I],
//      per-polarity Dark/Light variant editor, true 2D 3x3 Matugen scheme grid,
//      source seed (1..4), contrast level, and Save [S].
//   2. Night & Paper — Night Mode [M] with Kelvin & Gamma sliders,
//      interactive Auto Schedule (start/end time steppers + 24h timeline), and
//      Paper / Reading Filter [P] (Sepia / E-Ink + intensity).
import QtQuick
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: panel

    required property var theme
    property bool isOpen: false

    // Display state synced with Island.qml and persisted via `displayStateSet`.
    property bool nightMode: false
    property int nightKelvin: 3800
    property real nightGamma: 0.92
    property bool scheduleAuto: false
    property string scheduleStart: "18:30"
    property string scheduleEnd: "07:00"
    property bool paperMode: false
    property string paperStyle: "warm" // "warm" | "eink"
    property real paperStrength: 0.65

    property var toggleNightMode: () => {}
    property var updateDisplayState: patch => {}
    // fn(line): write one NDJSON command to the daemon socket.
    property var sendCommand: null

    signal focusRestoreRequested()
    signal closeRequested()

    readonly property int tabThemes: 0
    readonly property int tabStudio: 1
    readonly property int tabDisplay: 2
    readonly property var tabIcons: ["themes", "palette", "moon"]
    readonly property var tabLabels: ["Themes", "Studio", "Night"]
    property int tabIndex: tabThemes
    property bool hintsExpanded: false
    property int viewSlideDir: 1

    // Saved palettes from `lomo-ctl daemon` (`themeList`).
    property var palettes: []
    // Extra imported wallpaper paths (added via file/folder picker before saving).
    property var extraWallpapers: []
    property bool savingBusy: false
    property string toastMessage: ""
    // Last daemon action sent ("save" | "delete"), to word the result toast.
    property string pendingAction: ""
    // Id of the theme waiting for a second confirming Enter / click ("" = none).
    property string deleteArmedId: ""
    // False while Night Mode is on but its Auto Schedule window has not started.
    property bool nightEffectActive: true

    // True while the Studio name field has keyboard focus (typing).
    readonly property bool nameTyping: studioLoader.item ? studioLoader.item.nameField.inputActiveFocus : false

    // Footer rows per tab and state; `hintRows` sizes the footer in `preferredHeight`.
    readonly property var themesHintRows: {
        if (deleteArmedId !== "") {
            return [[{ key: "↵", label: "Confirm delete" }, { key: "Esc", label: "Cancel" }]];
        }
        const first = [{ key: "↑↓←→", label: "Browse" }];
        if (themesFocusZone === 0) first.push({ key: "↵", label: "Edit" });
        else if (themesFocusZone === 1) first.push({ key: "↵", label: "Select" });
        else {
            first.push({ key: "↵", label: "Apply" });
            first.push({ key: "E", label: "Edit" });
            if (palettes.length > 1) first.push({ key: "⌫", label: "Delete" });
        }
        first.push({ key: "N", label: "New" });
        return [first, [
            { key: "⇥", label: "Next Tab" },
            { key: "1-3", label: "Tabs" },
            { key: "⇧+⇥", label: "Widget" },
            { key: "Esc", label: "Close" }
        ]];
    }
    readonly property var studioHintRows: nameTyping
        ? [[{ key: "↵", label: "Done" }, { key: "Esc", label: "Done" }]]
        : [
            [
                { key: "↑↓←→", label: "Move" },
                { key: "↵", label: "Select" },
                { key: "R", label: "Name" },
                { key: "I", label: "Add" },
                { key: "S", label: "Save" }
            ],
            [
                { key: "⇥", label: "Next Tab" },
                { key: "1-3", label: "Tabs" },
                { key: "⇧+⇥", label: "Widget" },
                { key: "Esc", label: "Close" }
            ]
        ]
    readonly property var nightHintRows: {
        const first = [{ key: "↑↓", label: "Move" }];
        const f = displayFocusIndex;
        if (f === 1 || f === 2 || f === 7) first.push({ key: "←→", label: "Adjust" });
        else if (f === 4) { first.push({ key: "←→", label: "Pick" }); first.push({ key: "␣", label: "Step" }); }
        else if (f === 6) { first.push({ key: "←→", label: "Pick" }); first.push({ key: "␣", label: "Select" }); }
        else first.push({ key: "␣", label: "Toggle" });
        first.push({ key: "M", label: "Night" });
        first.push({ key: "P", label: "Paper" });
        return [first, [
            { key: "⇥", label: "Next Tab" },
            { key: "1-3", label: "Tabs" },
            { key: "⇧+⇥", label: "Widget" },
            { key: "Esc", label: "Close" }
        ]];
    }
    readonly property var hintRowsData: tabIndex === tabThemes ? themesHintRows
        : tabIndex === tabStudio ? studioHintRows
        : nightHintRows
    readonly property int hintRows: hintRowsData.length

    // Studio edits the polarity that is live: follow Dark/Light switches.
    Connections {
        target: panel.theme
        function onModeChanged() {
            panel.draftEditPolarity = panel.theme.mode === "light" ? "light" : "dark";
            panel.studioVariantCol = panel.draftEditPolarity === "light" ? 1 : 0;
            panel.syncStudioSchemeFocus();
        }
    }

    // --- Keyboard focus state across all 3 tabs ---
    // Tab 0 (Themes): zone 0 = Hero Edit, zone 1 = Action bar (0=Dark, 1=Light, 2=+New), zone 2 = Saved rail (0..N-1)
    // :focus-visible: hide keyboard focus bars until the first nav key; clear on pointer move/click.
    property bool keyNav: false
    property point lastPointerPos: Qt.point(-1, -1)
    property int themesFocusZone: -1

    function clearKeyNav() {
        keyNav = false;
        themesFocusZone = -1;
        studioFocusRow = -1;
        displayFocusIndex = -1;
    }

    function notePointerMove(p) {
        if (lastPointerPos.x >= 0 && (Math.abs(p.x - lastPointerPos.x) > 2 || Math.abs(p.y - lastPointerPos.y) > 2)) {
            if (keyNav) clearKeyNav();
        }
        lastPointerPos = p;
    }
    property int themesActionCol: 0
    property int themesRailIndex: 0
    // Tab 1 (Studio): row 0=Carousel, 1=Rename/Folder, 2=Edit Variant (0=Dark, 1=Light), 3=3x3 Schemes (true 2D), 4=Seed+Contrast (0..3=Seed, 4..6=Contrast), 5=Actions
    property int studioFocusRow: 0
    property int studioVariantCol: 0
    property int studioSchemeFocus: 0
    property int studioSeedContrastCol: 0
    property int studioNameCol: 0
    // Tab 2 (Night & Paper): 0=Night, 1=Temp, 2=Gamma, 3=Schedule, 4=Schedule steppers (0=Start-, 1=Start+, 2=End-, 3=End+), 5=Paper, 6=Style (0=Sepia, 1=E-Ink), 7=Strength
    property int displayFocusIndex: 0
    property int scheduleStepperCol: 0
    property int paperStyleFocusCol: 0

    // Studio dual Dark/Light draft state.
    property string draftEditingId: ""
    property string draftName: ""
    property string draftWallpaperPath: ""
    property int draftWpIndex: 0
    property string draftEditPolarity: "dark" // which polarity's style is being edited
    property string draftDarkScheme: "tonal-spot"
    property int draftDarkSeed: 0
    property real draftDarkContrast: 0.0
    property string draftLightScheme: "tonal-spot"
    property int draftLightSeed: 0
    property real draftLightContrast: 0.0

    readonly property string currentDraftScheme: draftEditPolarity === "light" ? draftLightScheme : draftDarkScheme
    readonly property int currentDraftSeed: draftEditPolarity === "light" ? draftLightSeed : draftDarkSeed
    readonly property real currentDraftContrast: draftEditPolarity === "light" ? draftLightContrast : draftDarkContrast

    function setCurrentDraftScheme(val) {
        if (draftEditPolarity === "light") draftLightScheme = val;
        else draftDarkScheme = val;
    }

    function setCurrentDraftSeed(val) {
        if (draftEditPolarity === "light") draftLightSeed = val;
        else draftDarkSeed = val;
    }

    function setCurrentDraftContrast(val) {
        if (draftEditPolarity === "light") draftLightContrast = val;
        else draftDarkContrast = val;
    }

    readonly property var matugenSchemes: [
        { id: "tonal-spot",  label: "Tonal Spot",  sat: 1.0,  hue: 0.0 },
        { id: "fidelity",    label: "Fidelity",    sat: 1.15, hue: 0.0 },
        { id: "content",     label: "Content",     sat: 0.95, hue: 0.02 },
        { id: "vibrant",     label: "Vibrant",     sat: 1.45, hue: 0.0 },
        { id: "expressive",  label: "Expressive",  sat: 1.35, hue: 0.12 },
        { id: "fruit-salad", label: "Fruit Salad", sat: 1.40, hue: -0.14 },
        { id: "rainbow",     label: "Rainbow",     sat: 1.30, hue: 0.26 },
        { id: "neutral",     label: "Neutral",     sat: 0.25, hue: 0.0 },
        { id: "monochrome",  label: "Monochrome",  sat: 0.0,  hue: 0.0 }
    ]

    // Semantic tokens provided by NotchTheme.qml.
    readonly property color paperColor: theme.paper
    readonly property color paperFg: theme.paperFg
    readonly property color softPaper: theme.softPaper
    readonly property color softWarm: theme.softWarning
    readonly property color warningFg: theme.warningFg

    // Deduplicated wallpaper library: imported extra files first, then saved palettes.
    readonly property var wallpaperPool: {
        const list = [];
        const seen = {};
        for (let i = 0; i < extraWallpapers.length; i++) {
            const p = extraWallpapers[i];
            if (!p || seen[p]) continue;
            seen[p] = true;
            list.push({ path: p, name: basenameNoExt(p), dark: null, light: null });
        }
        for (let j = 0; j < palettes.length; j++) {
            const pal = palettes[j];
            if (!pal.wallpaperPath || seen[pal.wallpaperPath]) continue;
            seen[pal.wallpaperPath] = true;
            list.push({
                path: pal.wallpaperPath,
                name: pal.name || pal.id,
                dark: pal.dark || null,
                light: pal.light || null
            });
        }
        return list;
    }

    readonly property var activePaletteObj: {
        for (let i = 0; i < palettes.length; i++) {
            if (theme.paletteId !== "" && palettes[i].id === theme.paletteId) {
                return palettes[i];
            }
        }
        // Daemons that predate `paletteId` only report the (non-unique) name.
        for (let j = 0; theme.paletteId === "" && j < palettes.length; j++) {
            if (palettes[j].name === theme.name || palettes[j].id === theme.name) {
                return palettes[j];
            }
        }
        return palettes.length > 0 ? palettes[0] : null;
    }

    // Hero card previews the currently selected rail palette (rail only has saved themes).
    readonly property var heroPaletteObj: {
        if (themesRailIndex >= 0 && themesRailIndex < palettes.length) {
            return palettes[themesRailIndex];
        }
        return activePaletteObj;
    }

    readonly property bool heroIsLiveActive: heroPaletteObj !== null
        && activePaletteObj !== null
        && heroPaletteObj.id === activePaletteObj.id

    // Compute a live Matugen-like color preview swatch for Studio (adapts to
    // wallpaper base swatch, polarity, scheme, seed index, and contrast).
    function previewSwatch(wpObj, mode, schemeId, seedIdx, contrastVal) {
        const base = wpObj
            ? (mode === "light" ? (wpObj.light || wpObj.dark) : (wpObj.dark || wpObj.light))
            : null;
        const rawBg = base && base.bg ? base.bg : (mode === "light" ? theme.knob : theme.bg);
        // `base.accent` is already the output of the palette's saved scheme (grey
        // for a Monochrome palette), so scaling it again would grey out every
        // tile. `colors[2..]` are the wallpaper-derived slots, independent of the
        // scheme: the seed picks one of them.
        const cols = base && base.colors ? base.colors : null;
        let rawAccent = base && base.accent ? base.accent : theme.accent;
        let fromSource = false;
        if (cols && cols.length > 2) {
            const src = Qt.color(cols[2 + (seedIdx % (cols.length - 2))]);
            if (src.hslSaturation > 0.08) {
                rawAccent = src;
                fromSource = true;
            }
        }

        let satMul = 1.0;
        let hueOff = 0.0;
        for (let i = 0; i < matugenSchemes.length; i++) {
            if (matugenSchemes[i].id === schemeId) {
                satMul = matugenSchemes[i].sat;
                hueOff = matugenSchemes[i].hue;
                break;
            }
        }

        const c = Qt.color(rawAccent);
        const seedShift = fromSource ? 0 : (seedIdx % 4) * 0.14;
        const baseHue = c.hslHue < 0 ? 0.6 : c.hslHue;
        const h1 = (baseHue + hueOff + seedShift + 2.0) % 1.0;
        const s1 = Math.min(1.0, Math.max(0.0, c.hslSaturation * satMul));
        const cBoost = contrastVal * 0.08;
        const l1 = mode === "light"
            ? Math.min(0.46, Math.max(0.26, 0.38 - cBoost))
            : Math.min(0.86, Math.max(0.58, 0.72 + cBoost));

        const h2 = (h1 + (schemeId === "rainbow" ? 0.33 : 0.08)) % 1.0;
        const s2 = Math.min(1.0, s1 * 0.65);
        const l2 = mode === "light" ? 0.44 : 0.74;

        return {
            bg: rawBg,
            accent: Qt.hsla(h1, s1, l1, 1.0),
            secondary: Qt.hsla(h2, s2, l2, 1.0)
        };
    }

    readonly property string headerTitle: {
        if (tabIndex === tabThemes) return "Themes";
        if (tabIndex === tabStudio) return "Studio";
        return "Night & Paper";
    }

    readonly property string headerSubtitle: {
        if (tabIndex === tabThemes) {
            const activeName = activePaletteObj ? activePaletteObj.name : (theme.name || "Appearance");
            return palettes.length + " saved · " + activeName;
        }
        if (tabIndex === tabStudio) {
            return (draftEditingId !== "" ? "Editing" : "New")
                + " · D:" + draftDarkScheme + " / L:" + draftLightScheme;
        }
        const parts = [];
        if (nightMode) parts.push(nightEffectActive ? nightKelvin + "K" : "Night waiting");
        if (paperMode) parts.push(paperStyle === "eink" ? "E-Ink" : "Sepia");
        parts.push(scheduleAuto ? (scheduleStart + "–" + scheduleEnd) : "Manual");
        return parts.join(" · ");
    }

    // --- Data-driven dynamic sizing (matches IslandBatteryPanel.qml) ---
    // 392 plus the 44 the rail takes with its spacing, for all three pages.
    readonly property real preferredWidth: 436
    readonly property real pageBodyHeight: {
        // 130 (hero) + 6 + 32 (Dark/Light + New bar) + 6 + 86 (rail)
        if (tabIndex === tabThemes) return 260;
        // 112 (carousel) + 6 + 38 (name bar) + 6 + 200 (style)
        if (tabIndex === tabStudio) return 362;
        // 252 (Night Mode + Auto Schedule) + 8 + 128 (Paper Filter)
        return 388;
    }
    readonly property real pageCardHeight: 6 + NotchMetrics.panelHeaderHeight + pageBodyHeight + 6
    readonly property real preferredHeight: 66 + pageCardHeight + 10 + NotchFormat.hintFooterHeight(hintRows, hintsExpanded)

    readonly property real contentHeight: preferredHeight - 66

    function basenameNoExt(path) {
        if (!path) return "";
        const slash = path.lastIndexOf("/");
        const file = slash >= 0 ? path.slice(slash + 1) : path;
        const dot = file.lastIndexOf(".");
        return dot > 0 ? file.slice(0, dot) : file;
    }

    function fileUrl(path) {
        if (!path) return "";
        if (path.startsWith("file://")) return path;
        return "file://" + path;
    }

    function showToast(msg) {
        toastMessage = msg;
        toastTimer.restart();
    }

    Timer {
        id: toastTimer
        interval: 2100
        onTriggered: panel.toastMessage = ""
    }

    // Smoothly scroll the Themes rail so `themesRailIndex` stays visible.
    function scrollRailToFocused() {
        const viewW = themesRail.width;
        const maxX = Math.max(0, themesRail.contentWidth - viewW);
        if (maxX <= 0) {
            railScrollAnim.stop();
            themesRail.contentX = 0;
            return;
        }
        const itemX = themesRailIndex * 98;
        const itemW = 92;
        let targetX = themesRail.contentX;
        if (itemX < targetX + 8) {
            targetX = Math.max(0, itemX - 8);
        } else if (itemX + itemW > targetX + viewW - 8) {
            targetX = Math.min(maxX, itemX + itemW - viewW + 8);
        }
        if (Math.abs(targetX - themesRail.contentX) > 1) {
            railScrollAnim.stop();
            railScrollAnim.to = targetX;
            railScrollAnim.restart();
        }
    }

    NumberAnimation {
        id: railScrollAnim
        target: themesRail
        property: "contentX"
        duration: 180
        easing.type: Easing.OutCubic
    }

    function syncRailToActive() {
        if (!activePaletteObj || palettes.length === 0) {
            themesRailIndex = 0;
            return;
        }
        for (let i = 0; i < palettes.length; i++) {
            if (palettes[i].id === activePaletteObj.id) {
                themesRailIndex = i;
                Qt.callLater(() => panel.scrollRailToFocused());
                return;
            }
        }
        themesRailIndex = 0;
    }

    // --- Public API called by Island.qml and shell.qml ---
    function refresh() {
        if (sendCommand) {
            sendCommand(JSON.stringify({ type: "themeList" }) + "\n");
            sendCommand(JSON.stringify({ type: "displayStateGet" }) + "\n");
        }
    }

    function openTab(i) {
        const idx = (i >= 0 && i < tabIcons.length) ? i : tabThemes;
        deleteArmedId = "";
        if (idx !== tabIndex) {
            viewSlideDir = idx > tabIndex ? 1 : -1;
        }
        tabIndex = idx;
        clearKeyNav();
        if (idx === tabThemes) {
            syncRailToActive();
        } else if (idx === tabStudio) {
            if (draftWallpaperPath === "") loadPaletteIntoDraft(activePaletteObj);
            studioVariantCol = draftEditPolarity === "light" ? 1 : 0;
            syncStudioSchemeFocus();
        } else if (idx === tabDisplay) {
            scheduleStepperCol = 0;
            paperStyleFocusCol = paperStyle === "eink" ? 1 : 0;
        }
        focusRestoreRequested();
    }

    function selectTab(i) {
        openTab(i);
    }

    function pickThemeFiles() {
        if (sendCommand) sendCommand(JSON.stringify({ type: "themePickFiles" }) + "\n");
    }

    function pickThemeFolder() {
        if (sendCommand) sendCommand(JSON.stringify({ type: "themePickFolder" }) + "\n");
    }

    function cycleTab(dir) {
        openTab((tabIndex + dir + tabIcons.length) % tabIcons.length);
    }

    function onClosed() {
        clearKeyNav();
        deleteArmedId = "";
        // An unsaved Studio draft does not outlive the panel: the next visit
        // starts from the active theme again.
        loadPaletteIntoDraft(activePaletteObj);
        if (studioLoader.item && studioLoader.item.nameField.inputActiveFocus) studioLoader.item.nameField.clearFocus();
    }

    function onThemeList(reply) {
        palettes = reply.palettes || [];
        // The theme being edited may just have been deleted: do not keep its id.
        if (draftEditingId !== "") {
            let found = false;
            for (let i = 0; i < palettes.length; i++) {
                if (palettes[i].id === draftEditingId) found = true;
            }
            if (!found) draftEditingId = "";
        }
        if (themesRailIndex >= palettes.length) {
            themesRailIndex = Math.max(0, palettes.length - 1);
        }
        if (tabIndex === tabThemes && isOpen) {
            syncRailToActive();
        }
        if (draftWallpaperPath === "" && activePaletteObj) {
            loadPaletteIntoDraft(activePaletteObj);
        }
    }

    function onThemeActionResult(reply) {
        savingBusy = false;
        const action = pendingAction;
        pendingAction = "";
        if (reply.ok) {
            if (action === "delete") {
                showToast("Deleted \"" + reply.id + "\"");
            } else if (action === "save") {
                showToast("Saved and applied \"" + reply.id + "\"");
                if (tabIndex === tabStudio) openTab(tabThemes);
            } else {
                showToast("Done");
            }
        } else if (reply.error) {
            showToast(reply.error);
        }
    }

    function onThemePickedFiles(reply) {
        const paths = reply.paths || [];
        if (paths.length === 0) {
            if (reply.error) showToast(reply.error);
            return;
        }
        const next = extraWallpapers.slice();
        for (let i = paths.length - 1; i >= 0; i--) {
            const p = paths[i];
            if (next.indexOf(p) < 0) next.unshift(p);
        }
        extraWallpapers = next;
        draftWpIndex = 0;
        draftWallpaperPath = paths[0];
        if (draftEditingId === "") {
            draftName = basenameNoExt(paths[0]);
        }
        showToast("Imported " + paths.length + (paths.length === 1 ? " wallpaper" : " wallpapers"));
    }

    function activePaletteId() {
        if (activePaletteObj) return activePaletteObj.id;
        return theme.name ? theme.name.toLowerCase().replace(/\s+/g, "-") : "";
    }

    function applyPalette(id, mode) {
        if (!id || !sendCommand) return;
        sendCommand(JSON.stringify({
            type: "themeApply",
            palette: id,
            mode: mode || theme.mode
        }) + "\n");
    }

    function applyPolarity(mode) {
        applyPalette(activePaletteId(), mode);
    }

    function syncStudioSchemeFocus() {
        const sch = currentDraftScheme;
        for (let i = 0; i < matugenSchemes.length; i++) {
            if (matugenSchemes[i].id === sch) {
                studioSchemeFocus = i;
                return;
            }
        }
        studioSchemeFocus = 0;
    }

    function loadPaletteIntoDraft(pal) {
        if (!pal) return;
        draftEditingId = pal.id || "";
        draftName = pal.name || pal.id || "";
        draftWallpaperPath = pal.wallpaperPath || "";
        draftEditPolarity = theme.mode || "dark";
        studioVariantCol = draftEditPolarity === "light" ? 1 : 0;
        draftDarkScheme = pal.scheme || "tonal-spot";
        draftDarkSeed = pal.sourceColorIndex !== undefined ? pal.sourceColorIndex : 0;
        draftDarkContrast = pal.contrast !== undefined ? pal.contrast : 0.0;
        draftLightScheme = pal.lightScheme || draftDarkScheme;
        draftLightSeed = pal.lightSourceColorIndex !== undefined ? pal.lightSourceColorIndex : draftDarkSeed;
        draftLightContrast = pal.lightContrast !== undefined ? pal.lightContrast : draftDarkContrast;
        syncStudioSchemeFocus();
        const pool = wallpaperPool;
        let idx = 0;
        for (let i = 0; i < pool.length; i++) {
            if (pool[i].path === draftWallpaperPath) {
                idx = i;
                break;
            }
        }
        draftWpIndex = idx;
    }

    function startNewTheme() {
        const pool = wallpaperPool;
        const nextIdx = pool.length > 0 ? ((draftWpIndex + 1) % pool.length) : 0;
        draftEditingId = "";
        draftWpIndex = nextIdx;
        draftWallpaperPath = pool.length > 0 ? pool[nextIdx].path : "";
        draftName = pool.length > 0 ? pool[nextIdx].name : "Custom Theme";
        draftEditPolarity = theme.mode || "dark";
        studioVariantCol = draftEditPolarity === "light" ? 1 : 0;
        draftDarkScheme = "tonal-spot";
        draftDarkSeed = 0;
        draftDarkContrast = 0.0;
        draftLightScheme = "tonal-spot";
        draftLightSeed = 0;
        draftLightContrast = 0.0;
        studioSchemeFocus = 0;
        studioSeedContrastCol = 0;
        openTab(tabStudio);
    }

    function stepDraftWallpaper(delta) {
        const pool = wallpaperPool;
        if (pool.length === 0) return;
        draftWpIndex = (draftWpIndex + delta + pool.length) % pool.length;
        draftWallpaperPath = pool[draftWpIndex].path;
        if (draftEditingId === "") {
            draftName = pool[draftWpIndex].name;
        }
    }

    function saveDraft() {
        if (savingBusy || !sendCommand) return;
        const wpPath = draftWallpaperPath || (wallpaperPool.length > 0 ? wallpaperPool[draftWpIndex].path : "");
        if (!wpPath) {
            showToast("Select a wallpaper first");
            return;
        }
        savingBusy = true;
        pendingAction = "save";
        showToast("Generating Dark + Light…");
        sendCommand(JSON.stringify({
            type: "themeSave",
            id: draftEditingId !== "" ? draftEditingId : null,
            name: draftName.trim() || basenameNoExt(wpPath) || "custom-theme",
            wallpaperPath: wpPath,
            scheme: draftDarkScheme,
            sourceColorIndex: draftDarkSeed,
            contrast: draftDarkContrast,
            lightScheme: draftLightScheme,
            lightSourceColorIndex: draftLightSeed,
            lightContrast: draftLightContrast,
            mode: theme.mode || "dark"
        }) + "\n");
    }

    function deleteTheme(id) {
        if (!id || !sendCommand) return;
        if (palettes.length <= 1) {
            showToast("Keep at least one theme");
            return;
        }
        pendingAction = "delete";
        sendCommand(JSON.stringify({ type: "themeDelete", id: id }) + "\n");
    }

    // Delete takes two steps (keyboard: Backspace/Delete then Enter; pointer: the
    // trash button then the same button as "Delete?"): a theme file is gone for good.
    function armDelete(id) {
        if (!id) return;
        if (palettes.length <= 1) {
            showToast("Keep at least one theme");
            return;
        }
        deleteArmedId = id;
    }

    function confirmDelete() {
        const id = deleteArmedId;
        deleteArmedId = "";
        deleteTheme(id);
    }

    function stepTime(hhmm, deltaMinutes) {
        const parts = (hhmm || "18:30").split(":");
        let mins = (parseInt(parts[0], 10) || 0) * 60 + (parseInt(parts[1], 10) || 0);
        mins = (mins + deltaMinutes + 1440) % 1440;
        const h = Math.floor(mins / 60);
        const m = mins % 60;
        return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m;
    }

    function timeToFraction(hhmm) {
        const parts = (hhmm || "18:30").split(":");
        const mins = (parseInt(parts[0], 10) || 0) * 60 + (parseInt(parts[1], 10) || 0);
        return Math.min(1, Math.max(0, mins / 1440));
    }

    function handleEscape() {
        if (deleteArmedId !== "") {
            deleteArmedId = "";
            return true;
        }
        if (studioLoader.item && studioLoader.item.nameField.inputActiveFocus) {
            studioLoader.item.nameField.clearFocus();
            focusRestoreRequested();
            return true;
        }
        return false;
    }

    function handleKeyPressed(event) {
        if (studioLoader.item && studioLoader.item.nameField.inputActiveFocus) {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Escape) {
                studioLoader.item.nameField.clearFocus();
                focusRestoreRequested();
                return true;
            }
            return false;
        }

        const k = event.key;
        const isEnter = (k === Qt.Key_Return || k === Qt.Key_Enter);
        const isSpace = (k === Qt.Key_Space);
        // One-shot actions ignore key repeat; steppers and sliders keep it.
        const once = !event.isAutoRepeat;

        // A pending delete is confirmed by Enter only; any other key cancels it.
        if (deleteArmedId !== "") {
            if (isEnter && once) confirmDelete();
            else if (k !== Qt.Key_Question) deleteArmedId = "";
            if (!(k === Qt.Key_Question || event.text === "?")) return true;
        }

        // Global panel shortcuts
        if ((k === Qt.Key_Question || event.text === "?") && once) {
            hintsExpanded = !hintsExpanded;
            return true;
        }
        // N starts a theme from Themes, M / P are the Night & Paper toggles:
        // each is listed in its own tab's hint bar only.
        if (k === Qt.Key_N && tabIndex === tabThemes) {
            if (once) startNewTheme();
            return true;
        }
        if (k === Qt.Key_M && tabIndex === tabDisplay) {
            if (once) toggleNightMode();
            return true;
        }
        if (k === Qt.Key_P && tabIndex === tabDisplay) {
            if (once) updateDisplayState({ paperMode: !paperMode });
            return true;
        }

        // --- TAB 0: THEMES keyboard navigation ---
        if (tabIndex === tabThemes) {
            if (k === Qt.Key_E && heroPaletteObj) {
                if (once) {
                    loadPaletteIntoDraft(heroPaletteObj);
                    openTab(tabStudio);
                }
                return true;
            }
            if (k === Qt.Key_Delete || k === Qt.Key_Backspace) {
                if (once && themesFocusZone === 2 && themesRailIndex >= 0 && themesRailIndex < palettes.length) {
                    armDelete(palettes[themesRailIndex].id);
                }
                return true;
            }
            if (k === Qt.Key_Down || k === Qt.Key_Up) {
                if (!keyNav || themesFocusZone < 0) {
                    keyNav = true;
                    themesFocusZone = 2;
                    syncRailToActive();
                    scrollRailToFocused();
                    return true;
                }
                themesFocusZone = (themesFocusZone + (k === Qt.Key_Down ? 1 : 2)) % 3;
                if (themesFocusZone === 2) scrollRailToFocused();
                return true;
            }
            if (k === Qt.Key_Left || k === Qt.Key_Right) {
                if (!keyNav || themesFocusZone < 0) {
                    keyNav = true;
                    themesFocusZone = 2;
                    syncRailToActive();
                    scrollRailToFocused();
                    return true;
                }
                if (themesFocusZone === 1) {
                    const dir = k === Qt.Key_Right ? 1 : -1;
                    themesActionCol = (themesActionCol + dir + 3) % 3;
                    return true;
                }
                themesFocusZone = 2;
                if (palettes.length > 0) {
                    themesRailIndex = (themesRailIndex + (k === Qt.Key_Right ? 1 : -1) + palettes.length) % palettes.length;
                    scrollRailToFocused();
                }
                return true;
            }
            if (isEnter || isSpace) {
                if (!once) return true;
                if (themesFocusZone === 0) {
                    if (heroPaletteObj) {
                        loadPaletteIntoDraft(heroPaletteObj);
                        openTab(tabStudio);
                    }
                    return true;
                }
                if (themesFocusZone === 1) {
                    if (themesActionCol === 0) {
                        applyPolarity("dark");
                    } else if (themesActionCol === 1) {
                        applyPolarity("light");
                    } else {
                        startNewTheme();
                    }
                    return true;
                }
                if (themesRailIndex >= 0 && themesRailIndex < palettes.length) {
                    applyPalette(palettes[themesRailIndex].id, theme.mode);
                    return true;
                }
                return true;
            }
            return false;
        }

        // --- TAB 1: STUDIO keyboard navigation (with true 2D 3x3 scheme grid) ---
        if (tabIndex === tabStudio) {
            if (!once && (k === Qt.Key_R || k === Qt.Key_I || k === Qt.Key_S || isEnter || isSpace)) return true;
            if (k === Qt.Key_R) {
                keyNav = true;
                studioFocusRow = 1;
                studioNameCol = 0;
                if (studioLoader.item) {
                    studioLoader.item.nameField.focusField();
                    studioLoader.item.nameField.selectAll();
                }
                return true;
            }
            if (k === Qt.Key_I) {
                pickThemeFiles();
                return true;
            }
            if (k === Qt.Key_S) {
                saveDraft();
                return true;
            }
            if (k === Qt.Key_Down) {
                if (!keyNav || studioFocusRow < 0) {
                    keyNav = true;
                    studioFocusRow = 0;
                    return true;
                }
                if (studioFocusRow === 3 && studioSchemeFocus < 6) {
                    studioSchemeFocus += 3;
                    return true;
                }
                studioFocusRow = (studioFocusRow + 1) % 5;
                if (studioFocusRow === 3) {
                    studioSchemeFocus = studioSchemeFocus % 3;
                }
                return true;
            }
            if (k === Qt.Key_Up) {
                if (!keyNav || studioFocusRow < 0) {
                    keyNav = true;
                    studioFocusRow = 0;
                    return true;
                }
                if (studioFocusRow === 3 && studioSchemeFocus >= 3) {
                    studioSchemeFocus -= 3;
                    return true;
                }
                studioFocusRow = (studioFocusRow + 4) % 5;
                if (studioFocusRow === 3) {
                    studioSchemeFocus = 6 + (studioSchemeFocus % 3);
                }
                return true;
            }
            if (k === Qt.Key_Left || k === Qt.Key_Right) {
                const dir = k === Qt.Key_Right ? 1 : -1;
                if (!keyNav || studioFocusRow < 0) {
                    keyNav = true;
                    studioFocusRow = 0;
                    return true;
                }
                if (studioFocusRow === 0) {
                    stepDraftWallpaper(dir);
                } else if (studioFocusRow === 1 && !(studioLoader.item && studioLoader.item.nameField.inputActiveFocus)) {
                    studioNameCol = Math.min(3, Math.max(0, studioNameCol + dir));
                } else if (studioFocusRow === 2) {
                    studioVariantCol = studioVariantCol === 0 ? 1 : 0;
                } else if (studioFocusRow === 3) {
                    const rowBase = Math.floor(studioSchemeFocus / 3) * 3;
                    const col = (studioSchemeFocus % 3 + dir + 3) % 3;
                    studioSchemeFocus = rowBase + col;
                } else if (studioFocusRow === 4) {
                    studioSeedContrastCol = (studioSeedContrastCol + dir + 7) % 7;
                }
                return true;
            }
            if (isEnter || isSpace) {
                if (studioFocusRow === 1) {
                    if (studioNameCol === 1) {
                        pickThemeFiles();
                    } else if (studioNameCol === 2) {
                        pickThemeFolder();
                    } else if (studioNameCol === 3) {
                        saveDraft();
                    } else {
                        if (studioLoader.item) {
                            studioLoader.item.nameField.focusField();
                            studioLoader.item.nameField.selectAll();
                        }
                    }
                } else if (studioFocusRow === 2) {
                    draftEditPolarity = studioVariantCol === 0 ? "dark" : "light";
                    syncStudioSchemeFocus();
                } else if (studioFocusRow === 3) {
                    setCurrentDraftScheme(matugenSchemes[studioSchemeFocus].id);
                } else if (studioFocusRow === 4) {
                    if (studioSeedContrastCol < 4) {
                        setCurrentDraftSeed(studioSeedContrastCol);
                    } else {
                        const contrastVals = [-0.35, 0.0, 0.5];
                        setCurrentDraftContrast(contrastVals[studioSeedContrastCol - 4]);
                    }
                }
                return true;
            }
            return false;
        }

        // --- TAB 2: NIGHT & PAPER keyboard navigation ---
        if (tabIndex === tabDisplay) {
            if (k === Qt.Key_Down) {
                if (!keyNav || displayFocusIndex < 0) {
                    keyNav = true;
                    displayFocusIndex = 0;
                    return true;
                }
                displayFocusIndex = (displayFocusIndex + 1) % 8;
                return true;
            }
            if (k === Qt.Key_Up) {
                if (!keyNav || displayFocusIndex < 0) {
                    keyNav = true;
                    displayFocusIndex = 0;
                    return true;
                }
                displayFocusIndex = (displayFocusIndex + 7) % 8;
                return true;
            }
            if (k === Qt.Key_Left || k === Qt.Key_Right) {
                if (!keyNav || displayFocusIndex < 0) {
                    keyNav = true;
                    displayFocusIndex = 0;
                    return true;
                }
                const dir = k === Qt.Key_Right ? 1 : -1;
                if (displayFocusIndex === 1) {
                    const nextK = Math.min(6000, Math.max(2400, nightKelvin + dir * 100));
                    updateDisplayState({ nightKelvin: nextK, nightMode: true });
                } else if (displayFocusIndex === 2) {
                    const nextG = Math.min(1.0, Math.max(0.60, Math.round((nightGamma + dir * 0.04) * 50) / 50));
                    updateDisplayState({ nightGamma: nextG, nightMode: true });
                } else if (displayFocusIndex === 4) {
                    scheduleStepperCol = (scheduleStepperCol + dir + 4) % 4;
                } else if (displayFocusIndex === 6) {
                    paperStyleFocusCol = paperStyleFocusCol === 0 ? 1 : 0;
                } else if (displayFocusIndex === 7) {
                    const nextS = Math.min(1.0, Math.max(0.20, Math.round((paperStrength + dir * 0.05) * 20) / 20));
                    updateDisplayState({ paperStrength: nextS, paperMode: true });
                }
                return true;
            }
            if (isSpace || isEnter) {
                if (!once && displayFocusIndex !== 4) return true;
                if (displayFocusIndex === 0) {
                    toggleNightMode();
                } else if (displayFocusIndex === 3) {
                    updateDisplayState({ scheduleAuto: !scheduleAuto });
                } else if (displayFocusIndex === 4) {
                    if (scheduleStepperCol === 0) {
                        updateDisplayState({ scheduleStart: stepTime(scheduleStart, -15), scheduleAuto: true });
                    } else if (scheduleStepperCol === 1) {
                        updateDisplayState({ scheduleStart: stepTime(scheduleStart, 15), scheduleAuto: true });
                    } else if (scheduleStepperCol === 2) {
                        updateDisplayState({ scheduleEnd: stepTime(scheduleEnd, -15), scheduleAuto: true });
                    } else {
                        updateDisplayState({ scheduleEnd: stepTime(scheduleEnd, 15), scheduleAuto: true });
                    }
                } else if (displayFocusIndex === 5) {
                    updateDisplayState({ paperMode: !paperMode });
                } else if (displayFocusIndex === 6) {
                    updateDisplayState({ paperStyle: paperStyleFocusCol === 0 ? "warm" : "eink", paperMode: true });
                }
                return true;
            }
            return false;
        }
        return false;
    }

    HoverHandler {
        onPointChanged: panel.notePointerMove(point.position)
    }

    // One page card with the rail (UI database entry `surfaces`), and the one footer under it.
    UiPageCard {
        id: pageChrome
        width: parent.width
        theme: panel.theme
        title: panel.headerTitle
        subtitle: panel.headerSubtitle
        bodyHeight: panel.pageBodyHeight
        railItems: [
            { icon: "grid_view", name: panel.tabLabels[0] },
            { icon: "palette", name: panel.tabLabels[1] },
            { icon: "dark_mode", name: panel.tabLabels[2] }
        ]
        currentIndex: panel.tabIndex
        onTabSelected: idx => panel.openTab(idx)
        onCloseClicked: panel.closeRequested()
    }

    UiHintFooter {
        y: pageChrome.height + 10
        width: parent.width
        theme: panel.theme
        expanded: panel.hintsExpanded
        rows: panel.hintRowsData
        onToggleRequested: panel.hintsExpanded = !panel.hintsExpanded
    }

    Column {
        anchors.fill: parent
        topPadding: pageChrome.contentY
        spacing: 0

        // --- Active Tab Content ---
        Item {
            x: pageChrome.contentX
            width: pageChrome.contentWidth
            height: panel.pageBodyHeight
            clip: true

            // =================================================================
            // TAB 0: THEMES (Hero + External Dark/Light & New + Saved Rail)
            // =================================================================
            NotchViewPane {
                anchors.fill: parent
                active: panel.tabIndex === panel.tabThemes
                slideDirection: panel.viewSlideDir

                Column {
                    anchors.fill: parent
                    spacing: 6

                    // Zone 0: Hero Card of currently browsed / active saved theme
                    Rectangle {
                        id: heroCard
                        width: parent.width
                        height: 130
                        radius: 6
                        clip: true
                        color: (panel.keyNav && panel.themesFocusZone === 0) ? theme.softHover : theme.softCard
                        Rectangle { visible: panel.keyNav && panel.themesFocusZone === 0; z: 5; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: Math.max(12, parent.height - 24); radius: 1; color: theme.accent }

                        readonly property var pal: panel.heroPaletteObj
                        readonly property var swatch: pal ? (theme.isLight && pal.light ? pal.light : pal.dark) : null

                        UiMediaArt {
                            anchors.fill: parent
                            theme: panel.theme
                            fallbackIcon: "image"
                            artRadius: 6
                            source: heroCard.pal && heroCard.pal.wallpaperPath ? panel.fileUrl(heroCard.pal.wallpaperPath) : ""
                        }

                        // Flat readability scrim behind bottom title row (no gradient).
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: heroBottomRow.top
                            anchors.topMargin: -8
                            anchors.bottom: parent.bottom
                            bottomLeftRadius: 6
                            bottomRightRadius: 6
                            color: Qt.rgba(0, 0, 0, 0.56)
                        }

                        // Top row: Active pill (only on the live theme) + Edit [E] button
                        Row {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 12
                            spacing: 8

                            Rectangle {
                                id: activePill
                                visible: panel.heroIsLiveActive
                                anchors.verticalCenter: parent.verticalCenter
                                width: activeLbl.implicitWidth + 12
                                height: 22
                                radius: 6
                                color: Qt.rgba(0, 0, 0, 0.58)

                                Text {
                                    id: activeLbl
                                    anchors.centerIn: parent
                                    text: "Active"
                                    color: theme.knob
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                }
                            }

                            Item { width: Math.max(0, parent.width - (activePill.visible ? activePill.width + 8 : 0) - editBtn.width - 8); height: 1 }

                            Rectangle {
                                id: editBtn
                                anchors.verticalCenter: parent.verticalCenter
                                width: editRow.implicitWidth + 16
                                height: 26
                                radius: 6
                                scale: editMouse.pressed ? 0.98 : 1.0
                                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                                color: (panel.keyNav && panel.themesFocusZone === 0) ? theme.accent
                                    : editMouse.containsMouse ? Qt.rgba(0, 0, 0, 0.78)
                                    : Qt.rgba(0, 0, 0, 0.58)

                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    visible: editMouse.pressed
                                    color: theme.fg
                                    opacity: 0.1
                                }

                                Row {
                                    id: editRow
                                    anchors.centerIn: parent
                                    spacing: 4

                                    UiIcon {
                                        anchors.verticalCenter: parent.verticalCenter
                                        theme: panel.theme
                                        name: "edit"
                                        color: (panel.keyNav && panel.themesFocusZone === 0) ? theme.accentFg : theme.knob
                                        size: 16
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Edit"
                                        color: (panel.keyNav && panel.themesFocusZone === 0) ? theme.accentFg : theme.knob
                                        font.family: theme.uiFontFamily
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                    }
                                }

                                MouseArea {
                                    id: editMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (heroCard.pal) {
                                            panel.loadPaletteIntoDraft(heroCard.pal);
                                            panel.openTab(panel.tabStudio);
                                        }
                                    }
                                }
                            }
                        }

                        // Bottom row: theme name + scheme/mode + 3-dot swatch
                        Row {
                            id: heroBottomRow
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: 12
                            spacing: 8

                            Column {
                                width: parent.width - 42
                                spacing: 3

                                Text {
                                    width: parent.width
                                    text: heroCard.pal ? heroCard.pal.name : (theme.name || "Appearance")
                                    color: theme.knob
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: 14
                                    font.weight: Font.Bold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    text: (theme.isLight ? "Light" : "Dark") + " · "
                                        + ((heroCard.pal && (theme.isLight ? heroCard.pal.lightScheme : heroCard.pal.scheme)) || "tonal-spot")
                                    color: Qt.rgba(1, 1, 1, 0.78)
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontCaption
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                }
                            }

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4
                                Repeater {
                                    model: [
                                        heroCard.swatch ? heroCard.swatch.bg : theme.bg,
                                        heroCard.swatch ? heroCard.swatch.accent : theme.accent,
                                        heroCard.swatch ? heroCard.swatch.secondary : theme.secondary
                                    ]
                                    delegate: Rectangle {
                                        required property string modelData
                                        width: 9
                                        height: 9
                                        radius: 4.5
                                        color: modelData
                                        border.width: 1 // audit-ok: swatch dot ring over cover art
                                        border.color: Qt.rgba(1, 1, 1, 0.32) // audit-ok: swatch dot ring over cover art
                                    }
                                }
                            }
                        }
                    }

                    // Zone 1: External Action Bar — [Dark (0) | Light (1)] + [+ New (N) (2)]
                    Row {
                        width: parent.width
                        height: 32
                        spacing: 6

                        UiSegmented {
                            width: parent.width - newBtn.width - 6
                            theme: panel.theme
                            items: ["Dark", "Light"]
                            icons: ["moon", "sun"]
                            currentIndex: theme.mode === "light" ? 1 : 0
                            focusedIndex: panel.keyNav && panel.themesFocusZone === 1 && panel.themesActionCol < 2
                                ? panel.themesActionCol : -1
                            onItemSelected: idx => {
                                panel.clearKeyNav();
                                panel.applyPolarity(idx === 0 ? "dark" : "light");
                            }
                        }

                        // External + New [N] button (col 2)
                        UiIconButton {
                            dense: false
                            id: newBtn
                            theme: panel.theme
                            tone: "accent"
                            icon: "plus"
                            label: "New theme"
                            keys: "N"
                            current: panel.keyNav && panel.themesFocusZone === 1 && panel.themesActionCol === 2
                            onClicked: {
                                panel.clearKeyNav();
                                panel.startNewTheme();
                            }
                        }
                    }

                    // Zone 2: Horizontal auto-scrolling rail (SAVED THEMES ONLY)
                    Flickable {
                        id: themesRail
                        width: parent.width
                        height: 86
                        contentWidth: railRow.implicitWidth
                        contentHeight: 86
                        clip: true
                        flickableDirection: Flickable.HorizontalFlick

                        Row {
                            id: railRow
                            spacing: 6
                            height: 86

                            Repeater {
                                model: panel.palettes
                                delegate: Rectangle {
                                    id: railCard
                                    required property var modelData
                                    required property int index
                                    readonly property bool isApplied: panel.activePaletteObj !== null
                                        && modelData.id === panel.activePaletteObj.id
                                    readonly property bool kbdFocused: panel.keyNav && panel.themesFocusZone === 2
                                        && panel.themesRailIndex === index

                                    width: 92
                                    height: 84
                                    radius: 6
                                    clip: true
                                    readonly property bool uiSection: true
                                    color: isApplied ? theme.softAccent
                                        : (railMouse.containsMouse || kbdFocused) ? theme.sectionActive
                                        : theme.sectionFill
                                    Rectangle { visible: kbdFocused; z: 5; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: Math.max(12, parent.height - 24); radius: 1; color: theme.accent }
                                    scale: railMouse.pressed ? 0.98 : 1.0

                                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                                    Rectangle {
                                        z: 4
                                        anchors.fill: parent
                                        radius: parent.radius
                                        visible: railMouse.pressed
                                        color: theme.fg
                                        opacity: 0.1
                                    }

                                    readonly property bool hovered: railMouse.containsMouse || delMouse.containsMouse
                                    readonly property bool deleteArmed: panel.deleteArmedId === modelData.id
                                    // Leaving the card cancels a pending delete.
                                    onHoveredChanged: if (!hovered && deleteArmed) panel.deleteArmedId = ""

                                    MouseArea {
                                        id: railMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            panel.clearKeyNav();
                                            panel.themesRailIndex = railCard.index;
                                            panel.applyPalette(railCard.modelData.id, theme.mode);
                                        }
                                    }

                                    UiMediaArt {
                                        id: railThumb
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        height: 46
                                        theme: panel.theme
                                        fallbackIcon: "image"
                                        artRadius: 6
                                        // Kept decoded while closed on purpose: unloading made the
                                        // thumbnails pop in 0.5 s after opening. `sourceSize` keeps them small.
                                        source: railCard.modelData.wallpaperPath ? panel.fileUrl(railCard.modelData.wallpaperPath) : ""
                                    }

                                    // Hover delete button (only when >1 theme exists). The first
                                    // click arms it ("Delete?"), the second one deletes.
                                    Rectangle {
                                        visible: (railCard.hovered || railCard.deleteArmed) && panel.palettes.length > 1
                                        anchors.top: parent.top
                                        anchors.right: parent.right
                                        anchors.margins: 4
                                        width: railCard.deleteArmed ? armedLbl.implicitWidth + 16 : 22
                                        height: 22
                                        radius: 6
                                        color: (delMouse.containsMouse || railCard.deleteArmed) ? theme.danger : Qt.rgba(0, 0, 0, 0.62)

                                        UiIcon {
                                            visible: !railCard.deleteArmed
                                            anchors.centerIn: parent
                                            theme: panel.theme
                                            name: "delete"
                                            color: theme.knob
                                            size: 16
                                        }

                                        Text {
                                            id: armedLbl
                                            visible: railCard.deleteArmed
                                            anchors.centerIn: parent
                                            text: "Delete?"
                                            color: theme.knob
                                            font.family: theme.uiFontFamily
                                            font.pixelSize: NotchMetrics.fontCaption
                                            font.weight: Font.Bold
                                        }

                                        MouseArea {
                                            id: delMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                panel.clearKeyNav();
                                                panel.themesRailIndex = railCard.index;
                                                if (railCard.deleteArmed) panel.confirmDelete();
                                                else panel.armDelete(railCard.modelData.id);
                                            }
                                        }
                                    }

                                    Column {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: railThumb.bottom
                                        anchors.margins: 6
                                        spacing: 3

                                        Text {
                                            width: parent.width
                                            text: railCard.modelData.name
                                            color: (kbdFocused || isApplied) ? theme.accent : theme.fg
                                            font.family: theme.uiFontFamily
                                            font.pixelSize: NotchMetrics.fontCaption
                                            font.weight: (kbdFocused || isApplied) ? Font.Bold : Font.DemiBold
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            width: parent.width
                                            text: (theme.isLight ? railCard.modelData.lightScheme : railCard.modelData.scheme) || "tonal-spot"
                                            color: theme.fgMuted
                                            font.family: theme.uiFontFamily
                                            font.pixelSize: NotchMetrics.fontMicro
                                            font.weight: Font.Medium
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // TAB 1: STUDIO (Dual Dark/Light Preview + True 2D 3x3 Scheme Grid)
            // =================================================================
            NotchViewPane {
                id: studioPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabStudio
                slideDirection: panel.viewSlideDir
                Loader {
                    id: studioLoader
                    anchors.fill: parent
                    active: (panel.isOpen && studioPane.active) || studioPane.visible
                    sourceComponent: IslandThemeStudio {
                        anchors.fill: parent
                        host: panel
                    }
                }
            }

            // =================================================================
            // TAB 2: NIGHT & PAPER (Variant A — Full Keyboard Navigation)
            // =================================================================
            NotchViewPane {
                id: nightPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabDisplay
                slideDirection: panel.viewSlideDir
                Loader {
                    id: nightLoader
                    anchors.fill: parent
                    active: (panel.isOpen && nightPane.active) || nightPane.visible
                    sourceComponent: IslandThemeNight {
                        anchors.fill: parent
                        host: panel
                    }
                }
            }
        }
    }

    // Toast: floats over the shortcut footer so the panel never resizes for it.
    Rectangle {
        z: 10
        visible: panel.toastMessage !== ""
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 24
        radius: 6
        color: theme.accent

        Text {
            anchors.centerIn: parent
            width: parent.width - 16
            horizontalAlignment: Text.AlignHCenter
            text: panel.toastMessage
            color: theme.accentFg
            font.family: theme.uiFontFamily
            font.pixelSize: NotchMetrics.fontBody
            font.weight: Font.Bold
            elide: Text.ElideRight
        }
    }
}
