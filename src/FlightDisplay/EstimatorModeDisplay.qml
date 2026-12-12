/****************************************************************************
 *
 * (c) 2009-2026 QGROUNDCONTROL PROJECT <http://www.qgroundcontrol.org>
 *
 * QGroundControl is licensed according to the terms in the file
 * COPYING.md in the root of the source code directory.
 *
 ****************************************************************************/

import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// Shows the estimator mode (ALIGN / NAV / GPS) reported by ANELLO PX4 in the spare
// ESTIMATOR_STATUS flag bits. "--" when all three flags are 0.
Item {
    id:             control
    implicitWidth:  mainLayout.width + (_toolsMargin * 2)
    implicitHeight: mainLayout.height + (_toolsMargin * 2)

    property var  _activeVehicle:   QGroundControl.multiVehicleManager.activeVehicle
    property Fact _estModeFact:     _activeVehicle && _activeVehicle.factExists("estimatorStatus.estMode") ? _activeVehicle.getFact("estimatorStatus.estMode") : null

    readonly property bool _modeActive: !!_estModeFact && _estModeFact.rawValue !== 0   // 0 = none, 1 = ALIGN, 2 = NAV, 3 = GPS

    QGCPalette { id: qgcPal; colorGroupEnabled: enabled }

    Rectangle {
        anchors.fill:   parent
        color:          qgcPal.window
        radius:         ScreenTools.defaultFontPixelWidth / 2
        opacity:        0.75
    }

    ColumnLayout {
        id:                 mainLayout
        anchors.margins:    _toolsMargin
        anchors.bottom:     parent.bottom
        anchors.left:       parent.left
        spacing:            0

        QGCLabel {
            text:           qsTr("Estimator mode")
            font.pointSize: ScreenTools.smallFontPointSize
            color:          qgcPal.text
        }

        QGCLabel {
            text:           _estModeFact ? _estModeFact.enumStringValue : qsTr("--")
            color:          _modeActive ? "lightgreen" : qgcPal.text
            font.pointSize: ScreenTools.largeFontPointSize
        }
    }
}
