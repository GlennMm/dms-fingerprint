import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Plugins
import qs.DCommon.Widgets

PluginComponent {
    id: root

    property var popoutService: null

    readonly property var svc: FingerprintService

    readonly property string statusText: {
        if (svc.mode === "enrolling")
            return svc.totalStages > 0 ? I18n.trFor("fingerprint", "Scan %1/%2").arg(svc.stage).arg(svc.totalStages) : I18n.trFor("fingerprint", "Enrolling…");
        if (svc.mode === "verifying")
            return I18n.trFor("fingerprint", "Touch the sensor");
        if (!svc.loaded)
            return "…";
        if (!svc.available)
            return I18n.trFor("fingerprint", "No reader");
        const n = svc.enrolled.length;
        if (n === 0)
            return I18n.trFor("fingerprint", "No fingers enrolled");
        if (n === 1)
            return I18n.trFor("fingerprint", "1 finger");
        return I18n.trFor("fingerprint", "%1 fingers").arg(n);
    }

    readonly property color iconColor: {
        if (svc.busy)
            return Theme.primary;
        if (!svc.available)
            return Theme.surfaceVariantText;
        return Theme.widgetIconColor;
    }

    // Control Center tile: click tests a match, expand shows the panel.
    ccWidgetIcon: svc.available ? "fingerprint" : "fingerprint_off"
    ccWidgetPrimaryText: I18n.trFor("fingerprint", "Fingerprint")
    ccWidgetSecondaryText: statusText
    ccWidgetIsActive: svc.busy || svc.enrolled.length > 0
    ccDetailHeight: 360

    onCcWidgetToggled: svc.busy ? svc.cancel() : svc.verify("")
    onCcWidgetExpanded: svc.refresh()

    ccDetailContent: Component {
        Item {
            implicitHeight: panel.implicitHeight

            FingerprintPanel {
                id: panel
                width: parent.width
            }
        }
    }

    popoutWidth: 440

    popoutContent: Component {
        PopoutComponent {
            headerText: I18n.trFor("fingerprint", "Fingerprint")
            detailsText: FingerprintService.deviceName || "fprintd"
            showCloseButton: true

            FingerprintPanel {
                width: parent.width
            }
        }
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS

            DIcon {
                name: root.svc.available ? "fingerprint" : "fingerprint_off"
                size: root.iconSize
                color: root.iconColor
                anchors.verticalCenter: parent.verticalCenter
            }

            StyledText {
                visible: root.svc.mode === "enrolling" && root.svc.totalStages > 0
                text: root.svc.stage + "/" + root.svc.totalStages
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.widgetTextColor
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXS

            DIcon {
                name: root.svc.available ? "fingerprint" : "fingerprint_off"
                size: root.iconSize
                color: root.iconColor
                anchors.horizontalCenter: parent.horizontalCenter
            }

            StyledText {
                visible: root.svc.mode === "enrolling" && root.svc.totalStages > 0
                text: root.svc.stage + "\n" + root.svc.totalStages
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.widgetTextColor
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }
}
