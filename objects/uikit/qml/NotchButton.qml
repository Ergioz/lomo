// Content-sized labelled button shared by notch panels: migrated onto the decided `UiButton` component (entry `button`).
// Keeps the existing NotchButton API (kind, focused, busy). `primary` and `soft` map to `main` (accent label, no solid accent fill).
import QtQuick
import "ui"

UiButton {
    property string kind: "neutral"
    property bool focused: false

    dense: false
    main: kind === "primary" || kind === "soft"
    current: focused
}
