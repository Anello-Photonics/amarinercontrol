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
import QtQuick.Dialogs
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls




import QGroundControl.FactControls

Item {
    id:         _root

    property Fact   _editorDialogFact: Fact { }
    property int    _rowHeight:         ScreenTools.defaultFontPixelHeight * 2
    property int    _rowWidth:          10 // Dynamic adjusted at runtime
    property bool   _searchFilter:      searchText.text.trim() != "" || controller.showModifiedOnly  ///< true: showing results of search
    property var    _searchResults      ///< List of parameter names from search results
    property var    _activeVehicle:     QGroundControl.multiVehicleManager.activeVehicle
    property bool   _showRCToParam:     _activeVehicle.px4Firmware
    property var    _appSettings:       QGroundControl.settingsManager.appSettings
    property var    _controller:        controller

    ParameterEditorController {
        id: controller
        onShellRebootError: (message) => mainWindow.showMessageDialog(qsTr("Reboot Vehicle"), message)
        onPresetResetFinished: (message) => mainWindow.showMessageDialog(qsTr("INS defaults"), message)
    }

    Timer {
        id:         clearTimer
        interval:   100;
        running:    false;
        repeat:     false
        onTriggered: {
            searchText.text = ""
            controller.searchText = ""
        }
    }

    QGCMenu {
        id:                 toolsMenu
        enabled:            !controller.presetResetInProgress
        QGCMenuItem {
            text:           qsTr("Refresh")
            onTriggered:	controller.refresh()
        }
        QGCMenuSeparator { }
        QGCMenuItem {
            text:           qsTr("Load from file for review...")
            onTriggered: {
                fileDialog.title =          qsTr("Load Parameters")
                fileDialog.openForLoad()
            }
        }
        QGCMenuItem {
            text:           qsTr("Save to file...")
            onTriggered: {
                fileDialog.title =          qsTr("Save Parameters")
                fileDialog.openForSave()
            }
        }
        QGCMenuSeparator { }
        QGCMenuItem {
            text:           qsTr("Reset to Maritime INS defaults...")
            enabled:        _activeVehicle && _activeVehicle.px4Firmware && !_activeVehicle.armed
            onTriggered:    mainWindow.showMessageDialog(qsTr("Reset to Maritime INS defaults"),
                                qsTr("Reset parameters to firmware defaults, then apply and save the Maritime INS configuration? IMU_MB_C_FACTORY will be set to 0 and IMU_MB_C_FTOG to 1. Serial number (IMU_MB_C_SN) and year (IMU_MB_C_YR) are preserved. All other MB calibration values reset to firmware defaults. Ethernet will use static IP 192.168.0.3, netmask 255.255.255.0, and gateway/DNS 192.168.0.254. Reboot afterward for all settings to take effect."),
                                Dialog.Cancel | Dialog.Ok,
                                function() { controller.resetToMaritimeDefaults() })
        }
        QGCMenuItem {
            text:           qsTr("Reset to Ground INS defaults...")
            enabled:        _activeVehicle && _activeVehicle.px4Firmware && !_activeVehicle.armed
            onTriggered:    mainWindow.showMessageDialog(qsTr("Reset to Ground INS defaults"),
                                qsTr("Reset parameters to firmware defaults, then apply and save the Ground INS configuration? EKF2_ZGYR_CTRL=1, EKF2_SWAY_CTRL=0, EKF2_GSWAY_CTRL=1, and EKF2_WTSPD_CTRL=63? IMU_MB_C_FACTORY will be set to 0 and IMU_MB_C_FTOG to 1. Serial number (IMU_MB_C_SN) and year (IMU_MB_C_YR) are preserved. All other MB calibration values reset to firmware defaults. Ethernet will use static IP 192.168.0.3, netmask 255.255.255.0, and gateway/DNS 192.168.0.254. Reboot afterward for all settings to take effect."),
                                Dialog.Cancel | Dialog.Ok,
                                function() { controller.resetToGroundDefaults() })
        }
        QGCMenuItem {
            text:           qsTr("Reset to Aerial INS defaults...")
            enabled:        _activeVehicle && _activeVehicle.px4Firmware && !_activeVehicle.armed
            onTriggered:    mainWindow.showMessageDialog(qsTr("Reset to Aerial INS defaults"),
                                qsTr("Reset parameters to firmware defaults, then apply and save the Aerial INS configuration? IMU_MB_C_FACTORY will be set to 0 and IMU_MB_C_FTOG to 1. Serial number (IMU_MB_C_SN) and year (IMU_MB_C_YR) are preserved. All other MB calibration values reset to firmware defaults. Ethernet will use static IP 192.168.0.3, netmask 255.255.255.0, and gateway/DNS 192.168.0.254. Reboot afterward for all settings to take effect."),
                                Dialog.Cancel | Dialog.Ok,
                                function() { controller.resetToAerialDefaults() })
        }
        QGCMenuItem {
            text:           qsTr("Reboot Vehicle")
            enabled:        _activeVehicle && !_activeVehicle.armed
            onTriggered:    mainWindow.showMessageDialog(qsTr("Reboot Vehicle"),
                                                         qsTr("Select Ok to reboot vehicle."),
                                                         Dialog.Cancel | Dialog.Ok,
                                                         function() { controller.rebootViaShell() })
        }
    }


    QGCFileDialog {
        id:             fileDialog
        folder:         _appSettings.parameterSavePath
        nameFilters:    [ qsTr("Parameter Files (*.%1)").arg(_appSettings.parameterFileExtension) , qsTr("All Files (*)") ]

        onAcceptedForSave: (file) => {
            controller.saveToFile(file)
            close()
        }

        onAcceptedForLoad: (file) => {
            close()
            if (controller.buildDiffFromFile(file)) {
                parameterDiffDialog.createObject(mainWindow).open()
            }
        }
    }

    Component {
        id: editorDialogComponent

        ParameterEditorDialog {
            fact:           _editorDialogFact
            showRCToParam:  _showRCToParam
        }
    }

    Component {
        id: parameterDiffDialog

        ParameterDiffDialog {
            paramController: _controller
        }
    }

    RowLayout {
        id:             header
        anchors.left:   parent.left
        anchors.right:  parent.right

        RowLayout {
            Layout.alignment:   Qt.AlignLeft
            spacing:            ScreenTools.defaultFontPixelWidth

            QGCTextField {
                id:                     searchText
                placeholderText:        qsTr("Search")
                onDisplayTextChanged:   controller.searchText = displayText
            }

            QGCButton {
                text: qsTr("Clear")
                onClicked: {
                    if(ScreenTools.isMobile) {
                        Qt.inputMethod.hide();
                    }
                    clearTimer.start()
                }
            }

            QGCCheckBox {
                text:       qsTr("Show modified only")
                checked:    controller.showModifiedOnly
                onClicked:  controller.showModifiedOnly = checked
                visible:    QGroundControl.multiVehicleManager.activeVehicle.px4Firmware
            }
        }

        QGCButton {
            Layout.alignment:   Qt.AlignRight
            text:               qsTr("Tools")
            onClicked:          toolsMenu.popup()
        }
    }

    QGCLabel {
        id: resetProgress
        anchors.top: header.bottom
        anchors.left: parent.left
        visible: controller.presetResetInProgress
        height: visible ? implicitHeight : 0
        text: controller.presetResetStatus
    }

    /// Group buttons
    QGCFlickable {
        id :                groupScroll
        width:              ScreenTools.defaultFontPixelWidth * 25
        anchors.top:        resetProgress.bottom
        anchors.bottom:     parent.bottom
        clip:               true
        pixelAligned:       true
        contentHeight:      groupedViewCategoryColumn.height
        flickableDirection: Flickable.VerticalFlick
        visible:            !_searchFilter

        ColumnLayout {
            id:             groupedViewCategoryColumn
            anchors.left:   parent.left
            anchors.right:  parent.right
            spacing:        Math.ceil(ScreenTools.defaultFontPixelHeight * 0.25)

            Repeater {
                model: controller.categories

                Column {
                    Layout.fillWidth:   true
                    spacing:            Math.ceil(ScreenTools.defaultFontPixelHeight * 0.25)


                    SectionHeader {
                        id:             categoryHeader
                        anchors.left:   parent.left
                        anchors.right:  parent.right
                        text:           object.name
                        checked:        object == controller.currentCategory

                        onCheckedChanged: {
                            if (checked) {
                                controller.currentCategory  = object
                            }
                        }
                    }

                    Repeater {
                        model: categoryHeader.checked ? object.groups : 0

                        QGCButton {
                            width:          ScreenTools.defaultFontPixelWidth * 25
                            text:           object.name
                            height:         _rowHeight
                            checked:        object == controller.currentGroup
                            autoExclusive:  true

                            onClicked: {
                                if (!checked) _rowWidth = 10
                                checked = true
                                controller.currentGroup = object
                            }
                        }
                    }
                }
            }
        }
    }

    TableView {
        id:                 tableView
        anchors.leftMargin: ScreenTools.defaultFontPixelWidth
        anchors.top:        resetProgress.bottom
        anchors.bottom:     parent.bottom
        anchors.left:       _searchFilter ? parent.left : groupScroll.right
        anchors.right:      parent.right
        columnSpacing:      ScreenTools.defaultFontPixelWidth
        rowSpacing:         ScreenTools.defaultFontPixelHeight / 4
        model:              controller.parameters
        contentWidth:       width
        clip:               true

        // Qt is supposed to adjust column widths automatically when larger widths come into view.
        // But it doesn't work. So we have to do it force a layout manually when we scroll.
        Timer {
            id:             forceLayoutTimer
            interval:       500
            repeat:         false
            onTriggered:    tableView.forceLayout()
        }

        onTopRowChanged: forceLayoutTimer.start()
        onModelChanged: {
            positionViewAtRow(0, TableView.AlignLeft | TableView.AlignTop)
            forceLayoutTimer.start()
        }

        delegate: Item {
            implicitWidth:  label.contentWidth
            implicitHeight: label.contentHeight
            clip:           true

            QGCLabel {
                id:                 label
                width:              column == 1 ? ScreenTools.defaultFontPixelWidth * 15 : contentWidth
                text:               column == 1 ? col1String() : display
                color:              column == 1 ? col1Color() : qgcPal.text
                maximumLineCount:   1
                elide:              column == 1 ? Text.ElideRight : Text.ElideNone

                Component.onCompleted: {
                    return
                    if (tableView.columnWidth(column) < width) {
                        console.log("setColumnWidth", column, width)
                        tableView.setColumnWidth(column, width)
                    }
                }

                function col1String() {
                    if (NetworkParameter.isNetwork(fact.name)) {
                        return NetworkParameter.display(fact.name, fact.rawValue)
                    }
                    if (fact.enumStrings.length === 0) {
                        return fact.valueString + " " + fact.units
                    }
                    if (fact.bitmaskStrings.length != 0) {
                        return fact.selectedBitmaskStrings.join(',')
                    }
                    return fact.enumStringValue
                }

                function col1Color() {
                    if (fact.defaultValueAvailable) {
                        return fact.valueEqualsDefault ? qgcPal.text : qgcPal.warningText
                    } else {
                        return qgcPal.text
                    }
                }
            }

            QGCMouseArea {
                anchors.fill: parent
                enabled: !controller.presetResetInProgress
                onClicked: mouse => {
                    _editorDialogFact = fact
                    editorDialogComponent.createObject(mainWindow).open()
                }
            }
        }
    }
}
