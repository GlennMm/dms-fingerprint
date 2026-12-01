import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets

// Status card plus a per-hand finger grid. Used by the bar popout and the
// Control Center detail view.
Column {
    id: root

    width: parent ? parent.width : 400
    spacing: Theme.spacingM

    readonly property var svc: FingerprintService

    function messageColor() {
        switch (svc.messageKind) {
        case "success":
            return Theme.success;
        case "warning":
            return Theme.warning;
        case "error":
            return Theme.error;
        default:
            return Theme.surfaceVariantText;
        }
    }

    function titleText() {
        if (svc.mode === "enrolling")
            return I18n.trFor("fingerprint", "Enrolling %1").arg(svc.prettyName(svc.activeFinger));
        if (svc.mode === "verifying")
            return I18n.trFor("fingerprint", "Testing fingerprint");
        if (!svc.loaded)
            return I18n.trFor("fingerprint", "Checking reader…");
        if (!svc.available)
            return I18n.trFor("fingerprint", "No fingerprint reader");
        const n = svc.enrolled.length;
        if (n === 0)
            return I18n.trFor("fingerprint", "No fingers enrolled");
        if (n === 1)
            return I18n.trFor("fingerprint", "1 finger enrolled");
        return I18n.trFor("fingerprint", "%1 fingers enrolled").arg(n);
    }

    Component.onCompleted: svc.refresh()

    StyledRect {
        width: parent.width
        height: statusColumn.implicitHeight + Theme.spacingM * 2
        radius: Theme.cornerRadius
        color: Theme.surfaceContainerHigh

        Column {
            id: statusColumn
            anchors.fill: parent
            anchors.margins: Theme.spacingM
            spacing: Theme.spacingS

            Row {
                width: parent.width
                spacing: Theme.spacingM

                DIcon {
                    id: statusIcon
                    name: svc.available ? "fingerprint" : "fingerprint_off"
                    size: Theme.iconSizeLarge
                    color: svc.busy || svc.enrolled.length > 0 ? Theme.primary : Theme.surfaceVariantText
                    anchors.verticalCenter: parent.verticalCenter

                    // Gated on duration: with animations off it would loop at 0ms.
                    SequentialAnimation on opacity {
                        running: svc.busy && Theme.longDuration > 0
                        loops: Animation.Infinite
                        onRunningChanged: if (!running)
                            statusIcon.opacity = 1
                        NumberAnimation {
                            to: 0.35
                            duration: Theme.longDuration
                            easing.type: Easing.InOutQuad
                        }
                        NumberAnimation {
                            to: 1
                            duration: Theme.longDuration
                            easing.type: Easing.InOutQuad
                        }
                    }
                }

                Column {
                    width: parent.width - statusIcon.width - actionButton.width - Theme.spacingM * 2
                    spacing: Theme.spacingXXS
                    anchors.verticalCenter: parent.verticalCenter

                    StyledText {
                        width: parent.width
                        elide: Text.ElideRight
                        font.pixelSize: Theme.fontSizeMedium
                        font.weight: Font.Medium
                        color: Theme.surfaceText
                        text: root.titleText()
                    }

                    StyledText {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        font.pixelSize: Theme.fontSizeSmall
                        color: svc.message ? root.messageColor() : Theme.surfaceVariantText
                        text: svc.message || (svc.available ? I18n.trFor("fingerprint", "Click a finger to enroll it") : "")
                        visible: text !== ""
                    }
                }

                DButton {
                    id: actionButton
                    anchors.verticalCenter: parent.verticalCenter
                    buttonHeight: Theme.iconSize + Theme.spacingM
                    iconName: svc.busy ? "close" : "verified_user"
                    text: svc.busy ? I18n.trFor("fingerprint", "Cancel") : I18n.trFor("fingerprint", "Test")
                    enabled: svc.busy || (svc.available && svc.enrolled.length > 0)
                    opacity: enabled ? 1 : 0.5
                    onClicked: svc.busy ? svc.cancel() : svc.verify("")
                }
            }

            Item {
                width: parent.width
                height: stageLabel.implicitHeight
                visible: svc.mode === "enrolling"

                Rectangle {
                    id: track
                    width: parent.width - stageLabel.width - Theme.spacingS
                    height: Theme.spacingXS + Theme.spacingXXS
                    radius: height / 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.withAlpha(Theme.primary, 0.2)

                    Rectangle {
                        width: track.width * svc.progress
                        height: parent.height
                        radius: parent.radius
                        color: Theme.primary

                        Behavior on width {
                            NumberAnimation {
                                duration: Theme.shortDuration
                                easing.type: Theme.standardEasing
                            }
                        }
                    }
                }

                StyledText {
                    id: stageLabel
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                    text: svc.totalStages > 0 ? svc.stage + "/" + svc.totalStages : svc.stage + ""
                }
            }
        }
    }

    Row {
        id: handsRow
        width: parent.width
        spacing: Theme.spacingS
        visible: svc.available

        Repeater {
            model: svc.hands

            Column {
                id: handColumn
                required property var modelData
                width: (handsRow.width - handsRow.spacing) / 2
                spacing: Theme.spacingXS

                StyledText {
                    text: handColumn.modelData.label
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                    leftPadding: Theme.spacingXS
                }

                Repeater {
                    model: svc.digits

                    FingerRow {
                        required property var modelData
                        width: handColumn.width
                        finger: svc.fingerName(handColumn.modelData.id, modelData.id)
                        label: modelData.label
                    }
                }
            }
        }
    }
}
