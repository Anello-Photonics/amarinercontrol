import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtCore
import QtPositioning

import QGroundControl
import QGroundControl.Controls
import "NmeaUpdate.js" as NmeaUpdate

QGCPopupDialog {
    id: root
    title: qsTr("NMEA map update")
    buttons: Dialog.Close

    property var coordinate: QtPositioning.coordinate()
    property string sendStatus: ""
    property int mode: NmeaUpdate.Mode.Align
    readonly property bool alignMode: mode === NmeaUpdate.Mode.Align
    property bool navConfirmOpen: false  // blocks auto-repeat sends while the NAV prompt is showing

    property var commandSettings: Settings {
        category: "NmeaCommands"
        property string destination: "192.168.0.3"
        property string destinationPort: "19551"
    }
    property Settings uncertaintySettings: Settings {
        category: "NmeaPositionInitialization"
        property alias horizontalUncertainty: horizontalAccuracyField.text
        property alias verticalUncertainty: verticalAccuracyField.text
        property alias headingUncertainty: headingAccuracyField.text
    }

    readonly property string sentence: NmeaUpdate.sentenceFromFields([
        utcField.text, latitudeField.text, longitudeField.text, altitudeField.text,
        horizontalAccuracyField.text, verticalAccuracyField.text,
        headingField.text, headingAccuracyField.text
    ], root.mode)

    function send() {
        const error = QGroundControl.linkManager.sendNmeaSentence(
            root.sentence, true,
            root.commandSettings.destination.trim() || "192.168.0.3",
            Number(root.commandSettings.destinationPort.trim() || "19551"))
        if (!error.length && root.alignMode) {
            NmeaUpdate.sendState.lastSentAlign = true
        }
        root.sendStatus = error.length ? error
            : (root.alignMode ? qsTr("Align update queued for transmission. Device acceptance is not confirmed.")
                              : qsTr("Nav update queued for transmission. Device acceptance is not confirmed."))
    }

    component UncertaintyInput: RowLayout {
        id: editor
        property alias text: valueField.text
        property string fieldName
        property string unitName: qsTr("meter")
        property real step: 1
        readonly property bool validValue: valueField.text.trim().length > 0 &&
                                          isFinite(Number(valueField.text)) && Number(valueField.text) > 0
        spacing: ScreenTools.defaultFontPixelWidth / 2

        function adjust(delta) {
            const next = Number(valueField.text) + delta
            if (next > 0) {
                valueField.text = String(Math.round(next * 100) / 100)
            }
        }

        QGCTextField {
            id: valueField
            Layout.fillWidth: true
            text: "5"
            placeholderText: qsTr("Positive, 1-sigma")
        }
        ColumnLayout {
            spacing: 0
            QGCButton {
                text: "\u25b2"
                Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 4
                topPadding: 0
                bottomPadding: 0
                enabled: editor.validValue
                Accessible.name: qsTr("Increase %1 by %2 %3").arg(editor.fieldName).arg(editor.step).arg(editor.unitName)
                onClicked: editor.adjust(editor.step)
            }
            QGCButton {
                text: "\u25bc"
                Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 4
                topPadding: 0
                bottomPadding: 0
                enabled: editor.validValue && Number(valueField.text) - editor.step > 0
                Accessible.name: qsTr("Decrease %1 by %2 %3").arg(editor.fieldName).arg(editor.step).arg(editor.unitName)
                onClicked: editor.adjust(-editor.step)
            }
        }
    }

    ColumnLayout {
        spacing: ScreenTools.defaultFontPixelHeight / 2

        // mode selection: the mode decides the PAPUPD flag, the user never types it
        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth

            QGCButton {
                text: qsTr("ALIGN mode")
                checkable: true
                checked: root.alignMode
                Layout.fillWidth: true
                onClicked: { root.mode = NmeaUpdate.Mode.Align; root.sendStatus = "" }
            }
            QGCButton {
                text: qsTr("NAV mode")
                checkable: true
                checked: !root.alignMode
                Layout.fillWidth: true
                onClicked: { root.mode = NmeaUpdate.Mode.Nav; root.sendStatus = "" }
            }
        }

        QGCLabel {
            Layout.maximumWidth: ScreenTools.defaultFontPixelWidth * 65
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: root.alignMode
                ? qsTr("ALIGN: vehicle stationary. Resets position and heading, then holds them. Sets the EKF origin if none exists. Rejected if a speed sensor reports motion or NAV mode is set.")
                : qsTr("NAV: vehicle moving. Shifts position only; heading is never changed. Needs an EKF origin (GPS, manual, or a previous ALIGN). NAV set until reboot or GPS returns: ALIGN cannot be used again.")
        }

        GridLayout {
            columns: 2
            columnSpacing: ScreenTools.defaultFontPixelWidth
            rowSpacing: ScreenTools.defaultFontPixelHeight / 2
            Layout.fillWidth: true

            QGCLabel { text: qsTr("UTC time (optional)") }
            QGCTextField {
                id: utcField
                Layout.fillWidth: true
                placeholderText: qsTr("hhmmss.ss or leave blank")
            }
            QGCLabel { text: qsTr("Latitude (degrees)") }
            QGCTextField {
                id: latitudeField
                Layout.fillWidth: true
                text: root.coordinate.isValid ? root.coordinate.latitude.toFixed(7) : ""
                placeholderText: qsTr("-90 to 90")
            }
            QGCLabel { text: qsTr("Longitude (degrees)") }
            QGCTextField {
                id: longitudeField
                Layout.fillWidth: true
                text: root.coordinate.isValid ? root.coordinate.longitude.toFixed(7) : ""
                placeholderText: qsTr("-180 to 180")
            }
            QGCLabel { text: qsTr("Altitude above MSL (m)") }
            QGCTextField {
                id: altitudeField
                text: "0"
                Layout.fillWidth: true
                placeholderText: qsTr("Used when align sets the origin")
            }
            QGCLabel { text: qsTr("Horizontal uncertainty (m)") }
            UncertaintyInput {
                id: horizontalAccuracyField
                Layout.fillWidth: true
                fieldName: qsTr("horizontal uncertainty")
            }
            QGCLabel { text: qsTr("Vertical uncertainty (m)") }
            UncertaintyInput {
                id: verticalAccuracyField
                Layout.fillWidth: true
                fieldName: qsTr("vertical uncertainty")
            }

            // heading: align only
            QGCLabel { text: qsTr("Heading (degrees)"); visible: root.alignMode }
            QGCTextField {
                id: headingField
                visible: root.alignMode
                Layout.fillWidth: true
                placeholderText: qsTr("0 to 360, or leave blank")
            }
            QGCLabel { text: qsTr("Heading uncertainty (deg)"); visible: root.alignMode && headingField.text.trim().length > 0 }
            UncertaintyInput {
                id: headingAccuracyField
                visible: root.alignMode && headingField.text.trim().length > 0
                Layout.fillWidth: true
                fieldName: qsTr("heading uncertainty")
                unitName: qsTr("degree")
            }
        }

        QGCLabel {
            Layout.maximumWidth: ScreenTools.defaultFontPixelWidth * 65
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: qsTr("Uncertainties are 1-sigma. Latitude and longitude start at the clicked map location (north/east positive). AMC calculates the checksum automatically.")
        }
        QGCLabel {
            Layout.maximumWidth: ScreenTools.defaultFontPixelWidth * 65
            Layout.fillWidth: true
            wrapMode: Text.WrapAnywhere
            text: root.sentence.length ? root.sentence
                : (root.alignMode
                   ? qsTr("Enter a valid position and/or heading with positive uncertainties. Optional UTC time must use hhmmss.ss.")
                   : qsTr("Enter a valid position with positive uncertainties. Optional UTC time must use hhmmss.ss."))
        }

        QGCButton {
            text: root.alignMode ? qsTr("Send ALIGN update") : qsTr("Send NAV update")
            enabled: root.sentence.length > 0 && root.opened && mainWindow.active
            autoRepeat: true
            autoRepeatDelay: 500
            autoRepeatInterval: 500
            onClicked: {
                if (root.navConfirmOpen) {
                    return
                }
                if (!root.alignMode && NmeaUpdate.sendState.lastSentAlign) {
                    root.navConfirmOpen = true
                    mainWindow.showMessageDialog(
                        qsTr("Switch to NAV mode?"),
                        qsTr("ALIGN mode will be disabled until reboot or GPS becomes available."),
                        Dialog.Ok | Dialog.Cancel,
                        function() {
                            NmeaUpdate.sendState.lastSentAlign = false   // latch on OK only; Cancel prompts again next time
                            root.send()
                        },
                        function() { root.navConfirmOpen = false })
                } else {
                    root.send()
                }
            }
        }
        QGCLabel {
            text: qsTr("Click to send once. Hold to repeat every 0.5 seconds.")
        }
        QGCLabel {
            Layout.maximumWidth: ScreenTools.defaultFontPixelWidth * 65
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: root.sendStatus
            visible: text.length > 0
        }
    }
}