/****************************************************************************
 *
 * (c) 2009-2020 QGROUNDCONTROL PROJECT <http://www.qgroundcontrol.org>
 *
 * QGroundControl is licensed according to the terms in the file
 * COPYING.md in the root of the source code directory.
 *
 ****************************************************************************/

import QtQuick
import "NetworkParameter.js" as NetworkParameter
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import QGroundControl
import QGroundControl.Controls



import QGroundControl.FactControls


QGCPopupDialog {
    id:         root
    title:      fact.componentId > 0 ? fact.name : qsTr("Value Editor")

    buttons:    Dialog.Save | (validate ? 0 : Dialog.Cancel)

    property Fact   fact
    property bool   showRCToParam:  false
    property bool   validate:       false
    property string validateValue
    property bool   setFocus:       true    ///< true: focus is set to text field on display, false: focus not set (works around strange virtual keyboard bug with FactValueSlider

    readonly property bool _networkAddress: NetworkParameter.isAddress(fact.name)
    readonly property bool _networkProtocol: fact.name === "NET_CFG_PROTO"
    readonly property bool _networkParameter: _networkAddress || _networkProtocol

    property real   _editFieldWidth:            ScreenTools.defaultFontPixelWidth * 20
    property bool   _longDescriptionAvailable:  fact.longDescription != ""
    property bool   _editingParameter:          fact.componentId != 0
    property bool   _allowForceSave:            QGroundControl.corePlugin.showAdvancedUI && _editingParameter
    property bool   _allowDefaultReset:         fact.defaultValueAvailable
    property bool   _showCombo:                 !_networkParameter && fact.enumStrings.length !== 0 && fact.bitmaskStrings.length === 0 && !validate
    property var    _numberedEnumStrings:       fact.enumStrings.map((label, idx) => qsTr("%1: %2").arg(fact.enumValues[idx]).arg(label))

    ParameterEditorController { id: controller; }

    QGCPalette { id: qgcPal; colorGroupEnabled: true }

    function _proposedFactValue() {
        if (_networkAddress) return NetworkParameter.parseAddress(valueField.text)
        if (_networkProtocol) return networkProtocolCombo.currentIndex
        if (bitmaskColumn.visible && !manualEntry.checked) {
            return bitmaskValue()
        } else if (factCombo.visible && !manualEntry.checked) {
            return fact.enumValues[factCombo.currentIndex]
        } else {
            return valueField.text
        }
    }

    function _saveFactValue() {
        if (_networkParameter) {
            const value = _proposedFactValue()
            if (value === null || (_networkProtocol && value < 0)) {
                validationError.text = _networkAddress
                    ? qsTr("Enter an IPv4 address with four numbers from 0 to 255 (for example, 192.168.0.3).")
                    : qsTr("Select a network protocol.")
                preventClose = true
                return false
            }
            const error = fact.validate(value, false)
            if (error !== "") {
                validationError.text = error
                preventClose = true
                return false
            }
            fact.rawValue = value
            return true
        }
        if (bitmaskColumn.visible && !manualEntry.checked) {
            fact.value = _proposedFactValue()
            fact.valueChanged(fact.value)
            return true
        } else if (factCombo.visible && !manualEntry.checked) {
            fact.enumIndex = factCombo.currentIndex
            return true
        } else {
            var errorString = fact.validate(valueField.text, forceSave.checked)
            if (errorString === "") {
                fact.value = valueField.text
                fact.valueChanged(fact.value)
                return true
            } else {
                validationError.text = errorString
                if (_allowForceSave) {
                    forceSave.visible = true
                }
                preventClose = true
                return false
            }
        }
    }

    onAccepted: {
        const proposedValue = _proposedFactValue()
        if (controller.shouldWarnAllMavlinkDisabled(fact, proposedValue)) {
            preventClose = true
            mainWindow.showMessageDialog(
                qsTr("MAVLink Disable Warning"),
                qsTr("Disabling both MAV_0_CONFIG and MAV_2_CONFIG turns off MAVLink telemetry. %1 may no longer be able to reconnect to the vehicle. Continue?")
                    .arg(QGroundControl.appName),
                Dialog.Ok | Dialog.Cancel,
                function() {
                    if (_saveFactValue()) {
                        close()
                    }
                })
            return
        }

        _saveFactValue()
    }

    function bitmaskValue() {
        var value = 0;
        for (var i = 0; i < fact.bitmaskValues.length; ++i) {
            var checkbox = bitmaskRepeater.itemAt(i)
            if (checkbox.checked) {
                value |= fact.bitmaskValues[i];
            }
        }
        return value
    }

    Component.onCompleted: {
        if (validate) {
            valueField.text = validateValue
            validationError.text = fact.validate(validateValue, false /* convertOnly */)
            if (_allowForceSave) {
                forceSave.visible = true
            }
        } else {
            valueField.text = _networkAddress ? NetworkParameter.display(fact.name, fact.rawValue) : fact.valueString
        }
    }

    ColumnLayout {
        width:      Math.min(mainWindow.width * .75, Math.max(ScreenTools.defaultFontPixelWidth * 60, editRow.width))
        spacing:    globals.defaultTextHeight

        QGCLabel {
            id:                 validationError
            Layout.fillWidth:   true
            wrapMode:           Text.WordWrap
            color:              qgcPal.warningText
            visible:            text !== ""
        }

        RowLayout {
            id:         editRow
            spacing:    ScreenTools.defaultFontPixelWidth

            QGCTextField {
                id:                 valueField
                width:              _editFieldWidth
                unitsLabel:         fact.units
                showUnits:          fact.units != ""
                focus:              setFocus && visible
                inputMethodHints:   (_networkAddress || fact.typeIsString || ScreenTools.isiOS) ? // iOS numeric keyboard has no done button, we can't use it
                                        Qt.ImhNone :
                                        Qt.ImhFormattedNumbersOnly  // Forces use of virtual numeric keyboard
                visible:            !_networkProtocol && (!_showCombo || validate || manualEntry.checked)
            }

            QGCComboBox {
                id: networkProtocolCombo
                width: _editFieldWidth
                model: NetworkParameter.protocolLabels()
                visible: _networkProtocol
                Component.onCompleted: currentIndex = _networkProtocol && Number(fact.rawValue) >= 0 && Number(fact.rawValue) <= 3 ? Number(fact.rawValue) : -1
            }

            QGCComboBox {
                id:             factCombo
                width:          _editFieldWidth
                model:          _numberedEnumStrings
                sizeToContents: true
                visible:        _showCombo
                focus:          setFocus && visible

                Component.onCompleted: {
                    // We can't bind directly to fact.enumIndex since that would add an unknown value
                    // if there are no enum strings.
                    if (_showCombo) {
                        currentIndex = fact.enumIndex
                    }
                }

                onCurrentIndexChanged: {
                    if (currentIndex >=0 && currentIndex < model.length) {
                        valueField.text = fact.enumValues[currentIndex]
                    }
                }
            }

            QGCButton {
                visible:    _allowDefaultReset
                text:       qsTr("Reset To Default")

                onClicked: {
                    fact.value = fact.defaultValue
                    fact.valueChanged(fact.value)
                    close()
                }
            }
        }

        Column {
            id:         bitmaskColumn
            spacing:    ScreenTools.defaultFontPixelHeight / 2
            visible:    !_networkParameter && fact.bitmaskStrings.length > 0

            Repeater {
                id:     bitmaskRepeater
                model:  fact.bitmaskStrings

                delegate : QGCCheckBox {
                    text : modelData
                    checked : fact.value & fact.bitmaskValues[index]

                    onClicked: {
                        valueField.text = bitmaskValue()
                    }
                }
            }
        }

        QGCLabel {
            Layout.fillWidth:   true
            wrapMode:           Text.WordWrap
            visible:            !longDescriptionLabel.visible
            text:               fact.shortDescription
        }

        QGCLabel {
            id:                 longDescriptionLabel
            Layout.fillWidth:   true
            wrapMode:           Text.WordWrap
            visible:            fact.longDescription != ""
            text:               fact.longDescription
        }

        Row {
            spacing: ScreenTools.defaultFontPixelWidth

            QGCLabel {
                id:         minValueDisplay
                text:       qsTr("Min: ") + fact.minString
                visible:    !_networkParameter && !fact.minIsDefaultForType
            }

            QGCLabel {
                text:       qsTr("Max: ") + fact.maxString
                visible:    !_networkParameter && !fact.maxIsDefaultForType
            }

            QGCLabel {
                text:       qsTr("Default: ") + (_networkParameter ? NetworkParameter.display(fact.name, fact.defaultValue) : fact.defaultValueString)
                visible:    _allowDefaultReset
            }
        }

        QGCLabel {
            visible:    fact.vehicleRebootRequired
            text:       qsTr("Vehicle reboot required after change")
        }

        QGCLabel {
            visible:    fact.qgcRebootRequired
            text:       qsTr("Application restart required after change")
        }

        QGCLabel {
            Layout.fillWidth:   true
            wrapMode:   Text.WordWrap
            text:       qsTr("Warning: Modifying values while vehicle is in flight can lead to vehicle instability and possible vehicle loss. ") +
                        qsTr("Make sure you know what you are doing and double-check your values before Save!")
            visible:    fact.componentId != -1
        }

        QGCCheckBox {
            id:         forceSave
            visible:    false
            text:       qsTr("Force save (dangerous!)")
        }

        QGCCheckBox {
            id:         _advanced
            text:       qsTr("Advanced settings")
            visible:    showRCToParam || factCombo.visible || bitmaskColumn.visible
        }

        // Checkbox to allow manual entry of enumerated or bitmask parameters
        QGCCheckBox {
            id:         manualEntry
            visible:    _advanced.checked && (factCombo.visible || bitmaskColumn.visible)
            text:       qsTr("Manual Entry")

            onClicked: {
                valueField.text = _networkAddress ? NetworkParameter.display(fact.name, fact.rawValue) : fact.valueString
            }
        }

        QGCButton {
            text:       qsTr("Set RC to Param")
            visible:    _advanced.checked && !validate && showRCToParam
            onClicked:  rcToParamDialog.createObject(mainWindow).open()
        }
    } // Column

    Component {
        id: rcToParamDialog

        RCToParamDialog {
            tuningFact: fact
        }
    }
}
