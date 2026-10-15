import QtQuick
import qs.Common

QtObject {
    function check(done) {
        Proc.runCommand("fingerprint.depCheck", ["sh", "-c", "command -v fprintd-list && command -v fprintd-enroll && command -v stdbuf"], (stdout, exitCode) => {
            if (exitCode === 0) {
                done(null);
                return;
            }
            done({
                "title": I18n.trFor("fingerprint", "fprintd is required"),
                "details": I18n.trFor("fingerprint", "Install fprintd (and coreutils for stdbuf), then re-enable this plugin.")
            });
        });
    }
}
