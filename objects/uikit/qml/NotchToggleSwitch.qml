// Shared pill toggle switch (34x20 track, 16px knob) for notch panels.
// Migrated onto the decided `UiSwitch` component (entry `switch`).
import QtQuick
import "ui"

UiSwitch {
    id: root

    property color onColor: theme.accent
}
