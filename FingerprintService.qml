pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Services

// Shared fprintd state, so the bar pill, its popout and the Control Center
// tile all see the same enrollment in progress.
Singleton {
    id: root

    readonly property var hands: [
        {
            "id": "left",
            "label": I18n.trFor("fingerprint", "Left hand")
        },
        {
            "id": "right",
            "label": I18n.trFor("fingerprint", "Right hand")
        }
    ]
    readonly property var digits: [
        {
            "id": "thumb",
            "label": I18n.trFor("fingerprint", "Thumb")
        },
        {
            "id": "index-finger",
            "label": I18n.trFor("fingerprint", "Index")
        },
        {
            "id": "middle-finger",
            "label": I18n.trFor("fingerprint", "Middle")
        },
        {
            "id": "ring-finger",
            "label": I18n.trFor("fingerprint", "Ring")
        },
        {
            "id": "little-finger",
            "label": I18n.trFor("fingerprint", "Little")
        }
    ]
    readonly property var fingerNames: ({
            "left-thumb": I18n.trFor("fingerprint", "Left thumb"),
            "left-index-finger": I18n.trFor("fingerprint", "Left index finger"),
            "left-middle-finger": I18n.trFor("fingerprint", "Left middle finger"),
            "left-ring-finger": I18n.trFor("fingerprint", "Left ring finger"),
            "left-little-finger": I18n.trFor("fingerprint", "Left little finger"),
            "right-thumb": I18n.trFor("fingerprint", "Right thumb"),
            "right-index-finger": I18n.trFor("fingerprint", "Right index finger"),
            "right-middle-finger": I18n.trFor("fingerprint", "Right middle finger"),
            "right-ring-finger": I18n.trFor("fingerprint", "Right ring finger"),
            "right-little-finger": I18n.trFor("fingerprint", "Right little finger")
        })

    property bool loaded: false
    property bool available: false
    property string deviceName: ""
    property var enrolled: []
    property int totalStages: 0

    // "idle" | "enrolling" | "verifying"
    property string mode: "idle"
    property string activeFinger: ""
    property int stage: 0
    property string message: ""
    // "info" | "success" | "warning" | "error"
    property string messageKind: "info"

    readonly property bool busy: mode !== "idle"
    readonly property real progress: totalStages > 0 ? Math.min(1, stage / totalStages) : 0

    function fingerName(hand, digit) {
        return hand + "-" + digit;
    }

    function prettyName(finger) {
        return fingerNames[finger] || finger;
    }

    function isEnrolled(finger) {
        return enrolled.indexOf(finger) !== -1;
    }

    function setMessage(text, kind) {
        message = text;
        messageKind = kind || "info";
    }

    function refresh() {
        Proc.runCommand("fingerprint-list", ["sh", "-c", "fprintd-list \"$USER\" 2>&1"], (out, code) => {
            root.loaded = true;
            if (code === 127) {
                root.available = false;
                root.setMessage(I18n.trFor("fingerprint", "fprintd is not installed"), "error");
                return;
            }
            const fingers = [];
            let device = "";
            for (const line of out.split("\n")) {
                let m = line.match(/^Fingerprints for user .+ on (.+) \(\w+\):$/);
                if (m) {
                    device = m[1];
                    continue;
                }
                m = line.match(/has no fingers enrolled for (.+)\.$/);
                if (m) {
                    device = m[1];
                    continue;
                }
                m = line.match(/^ - #\d+: (\S+)$/);
                if (m)
                    fingers.push(m[1]);
            }
            root.available = device !== "";
            root.deviceName = device;
            root.enrolled = fingers;
            if (!root.available && !root.busy)
                root.setMessage(I18n.trFor("fingerprint", "No fingerprint reader found"), "warning");
        }, 0, 10000, root);

        if (totalStages === 0)
            loadStages();
    }

    // Optional: needs busctl (systemd). Without it the progress bar has no total.
    function loadStages() {
        const script = "dev=$(busctl call net.reactivated.Fprint /net/reactivated/Fprint/Manager " + "net.reactivated.Fprint.Manager GetDefaultDevice | awk '{gsub(/\"/, \"\", $2); print $2}') && " + "busctl get-property net.reactivated.Fprint \"$dev\" net.reactivated.Fprint.Device num-enroll-stages | awk '{print $2}'";
        Proc.runCommand("fingerprint-stages", ["sh", "-c", script], (out, code) => {
            const n = parseInt(out.trim());
            if (code === 0 && n > 0)
                root.totalStages = n;
        }, 0, 10000, root);
    }

    function enroll(finger) {
        if (busy)
            return;
        mode = "enrolling";
        activeFinger = finger;
        stage = 0;
        setMessage(I18n.trFor("fingerprint", "Press your finger on the sensor"), "info");
        enrollProc.result = "";
        // Replacing an existing print: fprintd refuses to enroll over it.
        const cmd = isEnrolled(finger) ? "fprintd-delete \"$USER\" -f \"$1\" >/dev/null && exec stdbuf -oL fprintd-enroll -f \"$1\"" : "exec stdbuf -oL fprintd-enroll -f \"$1\"";
        enrollProc.command = ["sh", "-c", cmd, "sh", finger];
        enrollProc.running = true;
    }

    function verify(finger) {
        if (busy)
            return;
        if (enrolled.length === 0) {
            setMessage(I18n.trFor("fingerprint", "Enroll a finger first"), "warning");
            return;
        }
        mode = "verifying";
        activeFinger = finger || "";
        setMessage(I18n.trFor("fingerprint", "Touch the sensor"), "info");
        verifyProc.result = "";
        verifyProc.command = finger ? ["stdbuf", "-oL", "fprintd-verify", "-f", finger] : ["stdbuf", "-oL", "fprintd-verify"];
        verifyProc.running = true;
    }

    function cancel() {
        if (mode === "enrolling") {
            enrollProc.cancelled = true;
            enrollProc.running = false;
        } else if (mode === "verifying") {
            verifyProc.cancelled = true;
            verifyProc.running = false;
        }
    }

    function remove(finger) {
        if (busy)
            return;
        Proc.runCommand(null, ["sh", "-c", "fprintd-delete \"$USER\" -f \"$1\" 2>&1", "sh", finger], (out, code) => {
            if (code === 0) {
                root.setMessage(I18n.trFor("fingerprint", "%1 deleted").arg(root.prettyName(finger)), "info");
            } else {
                root.setMessage(I18n.trFor("fingerprint", "Could not delete %1").arg(root.prettyName(finger)), "error");
                ToastService.showError(I18n.trFor("fingerprint", "Fingerprint"), out.trim().split("\n").pop());
            }
            root.refresh();
        }, 0, 10000, root);
    }

    Process {
        id: enrollProc

        property string result: ""
        property bool cancelled: false

        stdout: SplitParser {
            onRead: line => {
                const m = line.match(/Enroll result: (\S+)/);
                if (!m) {
                    if (line.match(/failed|error/i))
                        enrollProc.result = line.trim();
                    return;
                }
                switch (m[1]) {
                case "enroll-stage-passed":
                    root.stage += 1;
                    root.setMessage(I18n.trFor("fingerprint", "Lift, then press again"), "info");
                    break;
                case "enroll-completed":
                    root.stage = root.totalStages > 0 ? root.totalStages : root.stage + 1;
                    enrollProc.result = "ok";
                    break;
                case "enroll-remove-and-retry":
                    root.setMessage(I18n.trFor("fingerprint", "Lift your finger fully, then press again"), "warning");
                    break;
                case "enroll-retry-scan":
                case "enroll-swipe-too-short":
                case "enroll-finger-not-centered":
                    root.setMessage(I18n.trFor("fingerprint", "Didn't read, press firmly and centred"), "warning");
                    break;
                case "enroll-duplicate":
                    enrollProc.result = I18n.trFor("fingerprint", "This finger is already stored on the sensor");
                    break;
                case "enroll-data-full":
                    enrollProc.result = I18n.trFor("fingerprint", "The sensor's storage is full");
                    break;
                default:
                    enrollProc.result = m[1];
                }
            }
        }

        stderr: SplitParser {
            onRead: line => {
                if (line.trim())
                    enrollProc.result = line.trim();
            }
        }

        onExited: (exitCode, exitStatus) => {
            const finger = root.prettyName(root.activeFinger);
            if (enrollProc.cancelled) {
                root.setMessage(I18n.trFor("fingerprint", "Enrollment cancelled"), "info");
            } else if (enrollProc.result === "ok") {
                root.setMessage(I18n.trFor("fingerprint", "%1 enrolled").arg(finger), "success");
                ToastService.showInfo(I18n.trFor("fingerprint", "Fingerprint"), I18n.trFor("fingerprint", "%1 enrolled").arg(finger));
            } else {
                const reason = enrollProc.result || I18n.trFor("fingerprint", "exit code %1").arg(exitCode);
                root.setMessage(I18n.trFor("fingerprint", "Enrollment failed: %1").arg(reason), "error");
            }
            enrollProc.cancelled = false;
            root.mode = "idle";
            root.activeFinger = "";
            root.refresh();
        }
    }

    Process {
        id: verifyProc

        property string result: ""
        property bool cancelled: false

        stdout: SplitParser {
            onRead: line => {
                const m = line.match(/Verify result: (\S+)/);
                if (!m)
                    return;
                switch (m[1]) {
                case "verify-match":
                    verifyProc.result = "match";
                    break;
                case "verify-no-match":
                    verifyProc.result = "no-match";
                    break;
                case "verify-retry-scan":
                case "verify-swipe-too-short":
                case "verify-finger-not-centered":
                case "verify-remove-and-retry":
                    root.setMessage(I18n.trFor("fingerprint", "Didn't read, touch again"), "warning");
                    break;
                default:
                    verifyProc.result = m[1];
                }
            }
        }

        stderr: SplitParser {
            onRead: line => {
                if (line.trim() && verifyProc.result === "")
                    verifyProc.result = line.trim();
            }
        }

        onExited: (exitCode, exitStatus) => {
            if (verifyProc.cancelled) {
                root.setMessage(I18n.trFor("fingerprint", "Test cancelled"), "info");
            } else if (verifyProc.result === "match") {
                root.setMessage(I18n.trFor("fingerprint", "Match, fingerprint recognised"), "success");
            } else if (verifyProc.result === "no-match") {
                root.setMessage(I18n.trFor("fingerprint", "No match"), "error");
            } else {
                const reason = verifyProc.result || I18n.trFor("fingerprint", "exit code %1").arg(exitCode);
                root.setMessage(I18n.trFor("fingerprint", "Test failed: %1").arg(reason), "error");
            }
            verifyProc.cancelled = false;
            root.mode = "idle";
            root.activeFinger = "";
        }
    }

    Component.onCompleted: refresh()
}
