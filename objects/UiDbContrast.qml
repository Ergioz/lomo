// UI database › contrast: logs the WCAG contrast of the colour pairs in `uidb/data/contrast-pairs.txt` on the real NotchTheme of each sample theme, dark and light, then quits. Run by `lomo uidb contrast`; the numbers cited in the entries come from here, not from hand calculation.
import QtQuick
import Quickshell
import Quickshell.Io
import "uidb/qml"
import "uikit/qml"

ShellRoot {
    id: root

    function lin(c) { return c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4); }
    function lum(c) { return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b); }
    function ratio(a, b) {
        const x = lum(a), y = lum(b);
        return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
    }
    // A foreground spec: a NotchTheme token, `token@alpha` or `#hex`, blended over `bg`.
    function paint(theme, spec, bg) {
        const m = /^(.+?)(?:@([0-9.]+))?$/.exec(spec.trim());
        const base = m[1].startsWith("#") ? Qt.color(m[1]) : theme[m[1]];
        const a = (m[2] !== undefined ? Number(m[2]) : 1) * (base.a !== undefined ? base.a : 1);
        return Qt.rgba(base.r * a + bg.r * (1 - a), base.g * a + bg.g * (1 - a), base.b * a + bg.b * (1 - a), 1);
    }

    Component { id: themeComponent; NotchTheme {} }

    FileView {
        path: Quickshell.shellPath("uidb/data/contrast-pairs.txt")
        blockLoading: true
        onLoaded: {
            const rows = text().split("\n").filter(l => l.trim() !== "" && !l.startsWith("#")).map(l => l.split("|").map(s => s.trim()));
            for (const t of UiDbState.themes) {
                for (const mode of ["dark", "light"]) {
                    const src = Object.assign({ name: t.id, mode: mode }, t[mode]);
                    const th = themeComponent.createObject(root, { sourceTheme: src, withAlpha: UiDbState.withAlpha });
                    for (const r of rows) {
                        const bg = r[2].startsWith("#") ? Qt.color(r[2]) : th[r[2]];
                        const fg = root.paint(th, r[1], bg);
                        console.log("CONTRAST|" + t.id + "|" + mode + "|" + r[0] + "|" + root.ratio(fg, bg).toFixed(2));
                    }
                    th.destroy();
                }
            }
            console.log("CONTRAST-DONE");
            Qt.quit();
        }
    }
}
