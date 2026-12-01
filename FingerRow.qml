import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets

// One finger: click to enroll; enrolled fingers get test and delete buttons.
// Delete needs a second click within a few seconds to confirm.
StyledRect {
    id: root

    property string finger: ""
    property string label: ""

    readonly property var svc: FingerprintService
    readonly property bool enrolled: svc.isEnrolled(finger)
    readonly property bool active: svc.busy && svc.activeFinger === finger
    property bool confirmDelete: false

    height: Theme.iconSize + Theme.spacingL
    radius: Theme.cornerRadius
    color: {
        if (active)
            return Theme.withAlpha(Theme.primary, 0.18);
        if (rowArea.containsMouse && !svc.busy)
            return Theme.surfaceContainerHighest;
        return Theme.surfaceContainerHigh;
    }
    opacity: svc.busy && !active ? 0.5 : 1

    Timer {
        id: confirmTimer
        interval: 3000
        onTriggered: root.confirmDelete = false
    }

    MouseArea {
        id: rowArea
        anchors.fill: parent
        hoverEnabled: true
        enabled: !svc.busy
        cursorShape: Qt.PointingHandCursor
        onClicked: svc.enroll(root.finger)
    }

    DIcon {
        id: fingerIcon
        anchors.left: parent.left
        anchors.leftMargin: Theme.spacingS
        anchors.verticalCenter: parent.verticalCenter
        name: root.enrolled ? "check_circle" : "fingerprint"
        size: Theme.iconSize - 4
        color: root.enrolled || root.active ? Theme.primary : Theme.surfaceVariantText
    }

    StyledText {
        anchors.left: fingerIcon.right
        anchors.leftMargin: Theme.spacingS
        anchors.right: buttons.left
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: root.label
        font.pixelSize: Theme.fontSizeMedium
        color: root.enrolled || root.active ? Theme.surfaceText : Theme.surfaceVariantText
    }

    Row {
        id: buttons
        anchors.right: parent.right
        anchors.rightMargin: Theme.spacingXS
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        DActionButton {
            visible: !root.enrolled && !svc.busy
            iconName: "add"
            buttonSize: Theme.iconSize + Theme.spacingXS
            iconColor: Theme.primary
            tooltipText: I18n.trFor("fingerprint", "Enroll")
            tooltipSide: "top"
            onClicked: svc.enroll(root.finger)
        }

        DActionButton {
            visible: root.enrolled && !svc.busy
            iconName: "verified_user"
            buttonSize: Theme.iconSize + Theme.spacingXS
            iconColor: Theme.surfaceVariantText
            tooltipText: I18n.trFor("fingerprint", "Test this finger")
            tooltipSide: "top"
            onClicked: svc.verify(root.finger)
        }

        DActionButton {
            visible: root.enrolled && !svc.busy
            iconName: root.confirmDelete ? "delete_forever" : "delete"
            buttonSize: Theme.iconSize + Theme.spacingXS
            iconColor: root.confirmDelete ? Theme.error : Theme.surfaceVariantText
            tooltipText: root.confirmDelete ? I18n.trFor("fingerprint", "Click again to delete") : I18n.trFor("fingerprint", "Delete")
            tooltipSide: "top"
            onClicked: {
                if (root.confirmDelete) {
                    root.confirmDelete = false;
                    confirmTimer.stop();
                    svc.remove(root.finger);
                } else {
                    root.confirmDelete = true;
                    confirmTimer.restart();
                }
            }
        }

        DActionButton {
            visible: root.active
            iconName: "close"
            buttonSize: Theme.iconSize + Theme.spacingXS
            iconColor: Theme.surfaceVariantText
            tooltipText: I18n.trFor("fingerprint", "Cancel")
            tooltipSide: "top"
            onClicked: svc.cancel()
        }
    }
}
