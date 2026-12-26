// Specimen of the month-grid entry: the real component `UiMonthGrid` showing December 2026 (`23` today, `18` selected, `24` hover/focus, event dots, holidays).
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "softCard"

    implicitWidth: grid.implicitWidth
    implicitHeight: grid.implicitHeight

    UiMonthGrid {
        id: grid
        theme: root.theme
        title: "December 2026"
        days: [
            { d: 30, inM: false, hol: false },
            { d: 1,  inM: true,  hol: false },
            { d: 2,  inM: true,  hol: false },
            { d: 3,  inM: true,  hol: false },
            { d: 4,  inM: true,  hol: false },
            { d: 5,  inM: true,  hol: false },
            { d: 6,  inM: true,  hol: true  },
            { d: 14, inM: true,  hol: false },
            { d: 15, inM: true,  hol: false },
            { d: 16, inM: true,  hol: false },
            { d: 17, inM: true,  hol: false },
            { d: 18, inM: true,  tones: [0], hol: false, sel: true },
            { d: 19, inM: true,  hol: false },
            { d: 20, inM: true,  hol: true  },
            { d: 21, inM: true,  hol: false },
            { d: 22, inM: true,  tones: [0, 1], hol: false },
            { d: 23, inM: true,  tones: [0], hol: false, now: true },
            { d: 24, inM: true,  hol: false, foc: true },
            { d: 25, inM: true,  tones: [0], hol: true  },
            { d: 26, inM: true,  hol: false },
            { d: 27, inM: true,  hol: true  }
        ]
    }
}
