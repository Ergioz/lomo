// Two-step confirmation state shared by every irreversible notch action
// (Kill, Quit, Forget, stop/restart, Kill Switch): the first press arms a
// target, a second press on the same target and action confirms. Any other
// key, Esc, or (for a pointer-armed target) the pointer leaving cancels.
//
//   NotchArm { id: arm }
//   if (arm.press(pid, "kill", false)) doTheKill();   // false = armed by key
//   arm.isArmed(pid, "kill")                          // style the button "Kill?"
//   arm.disarm()                                      // other key / Esc
//   arm.pointerLeft(pid)                              // pointer left the target
//
// The target is an identity (pid, address, unit), never a row number: lists
// re-sort and rebuild on every poll.
import QtQuick

QtObject {
    property string target: ""
    property string action: ""
    property bool byPointer: false

    readonly property bool armed: target !== ""

    function isArmed(t, a) {
        return target === String(t) && action === (a === undefined ? "" : a);
    }

    // Arms the target on the first call and returns false; returns true (and
    // disarms) when the same target and action are pressed again.
    function press(t, a, pointer) {
        const act = a === undefined ? "" : a;
        if (isArmed(t, act)) {
            disarm();
            return true;
        }
        target = String(t);
        action = act;
        byPointer = !!pointer;
        return false;
    }

    function disarm() {
        target = "";
        action = "";
        byPointer = false;
    }

    // Only a pointer-armed target is cancelled by the pointer leaving it.
    function pointerLeft(t) {
        if (byPointer && (t === undefined || target === String(t))) disarm();
    }
}
