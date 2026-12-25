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
            { d: 30, inM: false, dot: 0, hol: false },
            { d: 1,  inM: true,  dot: 0, hol: false },
            { d: 2,  inM: true,  dot: 0, hol: false },
            { d: 3,  inM: true,  dot: 0, hol: false },
            { d: 4,  inM: true,  dot: 0, hol: false },
            { d: 5,  inM: true,  dot: 0, hol: false },
            { d: 6,  inM: true,  dot: 0, hol: true  },
            { d: 14, inM: true,  dot: 0, hol: false },
            { d: 15, inM: true,  dot: 0, hol: false },
            { d: 16, inM: true,  dot: 0, hol: false },
            { d: 17, inM: true,  dot: 0, hol: false },
            { d: 18, inM: true,  dot: 1, hol: false, sel: true },
            { d: 19, inM: true,  dot: 0, hol: false },
            { d: 20, inM: true,  dot: 0, hol: true  },
            { d: 21, inM: true,  dot: 0, hol: false },
            { d: 22, inM: true,  dot: 2, hol: false },
            { d: 23, inM: true,  dot: 1, hol: false, now: true },
            { d: 24, inM: true,  dot: 0, hol: false, foc: true },
            { d: 25, inM: true,  dot: 1, hol: true  },
            { d: 26, inM: true,  dot: 0, hol: false },
            { d: 27, inM: true,  dot: 0, hol: true  }
        ]
    }
}
