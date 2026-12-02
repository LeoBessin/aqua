import QtQuick
import qs.config
import qs.components

Item {
    implicitWidth: 340
    implicitHeight: np.implicitHeight + 16
    property real radius: Appearance.radiusXl
    NowPlaying { id: np; anchors.fill: parent; anchors.margins: Appearance.radiusXl - Appearance.radiusLg }
}
