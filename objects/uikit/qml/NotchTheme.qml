// Adapted theme tokens and color helpers for the notch and perimeter screen
// frame, supporting both pure AMOLED black (#000000) in dark mode and pure
// white (#ffffff) in light mode with guaranteed legibility in both polarities.
import QtQuick

QtObject {
    id: notchTheme

    required property var sourceTheme
    required property var withAlpha
    property string uiFontFamily: "Google Sans Flex"

    // Qt.color("") warns, and the theme fields are empty until the daemon
    // sends the first theme: fall back to black for that moment.
    function colorOrBlack(hex) {
        return Qt.color(hex || "#000000");
    }

    function liftForBlack(hex, minLightness) {
        const c = colorOrBlack(hex);
        if (c.hslLightness >= minLightness) return c;
        if (c.hslHue < 0) {
            return Qt.hsla(0, 0, minLightness, c.a);
        }
        return Qt.hsla(c.hslHue, Math.max(c.hslSaturation, 0.35), minLightness, c.a);
    }

    function clampForLight(hex, maxLightness) {
        const c = colorOrBlack(hex);
        if (c.hslLightness <= maxLightness) return c;
        if (c.hslHue < 0) {
            return Qt.hsla(0, 0, maxLightness, c.a);
        }
        return Qt.hsla(c.hslHue, Math.max(c.hslSaturation, 0.42), maxLightness, c.a);
    }

    function mixColors(colorA, colorB, t) {
        const a = colorOrBlack(colorA);
        const b = colorOrBlack(colorB);
        const k = Math.max(0, Math.min(1, t));
        return Qt.rgba(
            a.r + (b.r - a.r) * k,
            a.g + (b.g - a.g) * k,
            a.b + (b.b - a.b) * k,
            a.a + (b.a - a.a) * k
        );
    }

    readonly property string name: sourceTheme.name
    // Palette file stem (empty until the daemon writes it): unique, unlike `name`.
    readonly property string paletteId: sourceTheme.paletteId || ""
    readonly property string mode: sourceTheme.mode
    readonly property bool isLight: sourceTheme.mode === "light"
    // Dark mode stays pure AMOLED black (#000000) to merge with the hardware
    // display bezel; Light mode uses a softly theme-tinted off-white shell so
    // elevated pure-white cards separate cleanly without glare (Apple HIG / M3).
    readonly property color bg: isLight
        ? mixColors("#f2f4f8", sourceTheme.surface || "#f2f4f8", 0.35)
        : "#000000"
    readonly property color fg: isLight
        ? clampForLight(sourceTheme.fg, 0.16)
        : liftForBlack(sourceTheme.fg, 0.90)
    readonly property color fgMuted: isLight
        ? withAlpha(fg, 0.68)
        : liftForBlack(sourceTheme.fgMuted, 0.62)
    readonly property color accent: isLight
        ? clampForLight(sourceTheme.accent, 0.44)
        : liftForBlack(sourceTheme.accent, 0.58)
    readonly property color accentFg: isLight ? "#ffffff" : "#000000"
    readonly property color secondary: isLight
        ? clampForLight(sourceTheme.secondary, 0.46)
        : liftForBlack(sourceTheme.secondary, 0.58)
    // Categorical series (entry `series-palette`, chosen 2026-12-26 option D of the series-palette prototype): the accent's hue turned by 0, 90, 180 and 270 degrees, with the accent's saturation and lightness (HSL), for the segments of a stacked bar and the dots of its legend, in the order of the data. Not semantic: never a state.
    function seriesColor(step) {
        const h = accent.hslHue < 0 ? 0 : accent.hslHue;
        return Qt.hsla((h + step * 0.25) % 1, accent.hslSaturation, accent.hslLightness, 1);
    }
    readonly property color series1: seriesColor(0)
    readonly property color series2: seriesColor(1)
    readonly property color series3: seriesColor(2)
    readonly property color series4: seriesColor(3)
    // Temperature scale (entry `range-bar`), cold to hot, fixed: the same temperature has the same colour in every week and theme.
    readonly property color tempCold: isLight ? "#2563c9" : "#6ea8fe"
    readonly property color tempCool: isLight ? "#0e8190" : "#5cd0d6"
    readonly property color tempMild: isLight ? "#8a7100" : "#f2d45c"
    readonly property color tempWarm: isLight ? "#c2590a" : "#ff9f52"
    readonly property color tempHot: isLight ? "#c22f2f" : "#ff6b6b"
    function temperatureColor(celsius) {
        return celsius < 5 ? tempCold : celsius < 12 ? tempCool : celsius < 19 ? tempMild : celsius < 26 ? tempWarm : tempHot;
    }
    readonly property color border: withAlpha(fg, isLight ? 0.12 : 0.16)
    readonly property color borderMuted: withAlpha(fg, isLight ? 0.18 : 0.24)
    readonly property color stroke: withAlpha(accent, isLight ? 0.22 : 0.18)

    // Theme-tinted interior surfaces for expanded panels (keeps outer notch
    // pure #000000 / #ffffff while giving cards and pills palette warmth).
    readonly property color surfaceBase: mixColors(
        bg,
        sourceTheme.surfaceHigh || sourceTheme.surface || accent,
        isLight ? 0.55 : 0.65
    )
    readonly property color surfaceCard: mixColors(surfaceBase, accent, isLight ? 0.05 : 0.06)
    readonly property color surfaceCardHover: mixColors(surfaceBase, accent, isLight ? 0.12 : 0.13)
    readonly property color surfacePill: mixColors(bg, accent, isLight ? 0.14 : 0.20)
    readonly property color cardBorder: mixColors(
        withAlpha(fg, isLight ? 0.08 : 0.10),
        withAlpha(accent, isLight ? 0.22 : 0.24),
        0.45
    )
    readonly property color cardBorderAccent: withAlpha(accent, isLight ? 0.44 : 0.50)

    readonly property color shimmer: isLight
        ? Qt.rgba(0, 0, 0, 0.22)
        : Qt.rgba(1, 1, 1, 0.38)
    readonly property color knob: "#ffffff"

    // Semantic status tokens adapted for pure black / pure white.
    readonly property color danger: isLight
        ? clampForLight(sourceTheme.error || "#d93025", 0.48)
        : liftForBlack(sourceTheme.error || "#ff5c6c", 0.66)
    readonly property color warning: isLight ? "#d9622b" : "#ff8a65"
    readonly property color success: isLight ? "#2e854e" : "#6ec98a"

    // Bento Soft-Fill surface tokens (elevated #ffffff cards on off-white shell
    // in light mode; theme-tinted soft fills on pure black in dark mode).
    readonly property color softCard: isLight
        ? "#ffffff"
        : mixColors(bg, mixColors(fg, accent, 0.16), 0.085)
    readonly property color softHover: isLight
        ? mixColors("#ffffff", accent, 0.045)
        : mixColors(bg, mixColors(fg, accent, 0.18), 0.135)
    readonly property color softDeep: isLight
        ? mixColors(bg, fg, 0.055)
        : mixColors(bg, fg, 0.048)
    // No hairlines: a level is told apart by its tone alone. A translucent 1px outline around a gradient is
    // the recipe of a glass surface. Fully transparent, so the widgets that still set a 1px border keep
    // their geometry and show none; the colour stays a token in case a state needs an outline again.
    readonly property color softBorder: withAlpha(fg, 0.0)

    // Surfaces (UI database entry `surfaces`): the panel, the page card and its recessed `bg` sections; `softHover` is the current item.
    // Flat fills, no gradient, no outline. `groupFill` is left for the sites not yet migrated.
    // The `Gradient` objects with equal stops keep the old `gradient:` sites working.
    readonly property color cardFill: softCard
    readonly property color groupFill: softDeep
    // A section cut into the page card and its current row (entry `surfaces`): in light the section is darker than the panel and the current row is white, because `softHover` on `bg` is 1.04 there.
    readonly property color sectionFill: isLight ? softDeep : bg
    readonly property color sectionCurrent: isLight ? softCard : softHover
    // A whole section that is current: white would merge it with the card in light, so it darkens there.
    readonly property color sectionActive: isLight ? Qt.tint(softDeep, withAlpha(fg, 0.06)) : softHover
    // The resting fill of a control (button, segmented track, field, icon well): `softDeep`, but white in a light section, which is `softDeep` itself. A section says so with `uiSection: true`.
    function inSection(item) {
        for (let p = item.parent; p; p = p.parent)
            if (p.uiSection === true) return true;
        return false;
    }
    function whiteInSection(item) {
        if (isLight)
            for (let p = item.parent; p; p = p.parent) {
                // A current row is white: what sits on it keeps the usual fill.
                if (p.uiCurrent === true) return false;
                if (p.uiSection === true) return true;
            }
        return false;
    }
    function controlFill(item) {
        return whiteInSection(item) ? softCard : softDeep;
    }
    // The hover or current tone of a row or a cell, on whatever it sits: white in a light section, `softHover` elsewhere.
    function currentFill(item) {
        return whiteInSection(item) ? softCard : softHover;
    }
    // The pointer or keys on a control: a white one in a light section darkens, `softHover` on white is invisible there.
    function hoverFill(item) {
        return whiteInSection(item) ? sectionActive : softHover;
    }
    // The empty track of a bar follows the same rule.
    function trackFill(item) {
        return whiteInSection(item) ? softCard : softTrack;
    }
    readonly property Gradient cardGradient: Gradient {
        GradientStop { position: 0.0; color: notchTheme.cardFill }
        GradientStop { position: 1.0; color: notchTheme.cardFill }
    }
    readonly property Gradient groupGradient: Gradient {
        GradientStop { position: 0.0; color: notchTheme.groupFill }
        GradientStop { position: 1.0; color: notchTheme.groupFill }
    }
    // Zero-alpha counterpart of softHover so ColorAnimation never interpolates
    // through rgba(0, 0, 0, 0) ("transparent") and flashes dark in light mode.
    readonly property color softClear: withAlpha(softHover, 0.0)
    readonly property color softIconWell: withAlpha(fg, isLight ? 0.075 : 0.12)
    // Plate behind third-party tray icons: they are drawn for a dark panel
    // (white glyphs), so Light gets a dark plate to keep them readable.
    readonly property color trayIconPlate: isLight ? withAlpha(fg, 0.82) : softIconWell
    // Pre-composited opaque soft semantic fills so ColorAnimation between
    // softCard/softHover/softDeep (alpha 1.0) and semantic states never
    // interpolates alpha independently and flashes saturated/gray mid-transition.
    readonly property color softTrack: mixColors(softCard, fg, isLight ? 0.11 : 0.18)
    readonly property color softAccent: mixColors(softCard, accent, isLight ? 0.14 : 0.16)
    readonly property color softAccentFill: mixColors(softCard, accent, isLight ? 0.24 : 0.28)
    readonly property color softDanger: mixColors(softCard, danger, isLight ? 0.10 : 0.13)
    readonly property color softDangerHighlight: mixColors(softCard, danger, isLight ? 0.18 : 0.22)
    readonly property color softDangerFill: mixColors(softCard, danger, isLight ? 0.24 : 0.28)
    readonly property color softSuccess: mixColors(softCard, success, isLight ? 0.14 : 0.16)
    readonly property color softWarning: mixColors(softCard, warning, isLight ? 0.14 : 0.16)
    readonly property color warningFg: isLight ? "#ffffff" : "#000000"
    readonly property color paper: isLight ? "#9c7538" : "#e6c999"
    readonly property color paperFg: isLight ? "#ffffff" : "#000000"
    readonly property color softPaper: mixColors(softCard, paper, isLight ? 0.13 : 0.15)
    // Display color-temperature & 24h daylight spectrum stops (Night & Paper tab).
    readonly property color warmDeep: "#ff7043"
    readonly property color warmMid: "#ffb74d"
    readonly property color warmSoft: "#ffe0b2"
    readonly property color coolDay: "#8ad0ef"
}
