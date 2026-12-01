// WeatherCard.qml — the macOS Weather widget: a sky gradient that follows the
// conditions and time of day, big temperature, hourly strip (sunrise/sunset
// spliced in) and daily range bars on a cold→warm ramp.
// Clicking the header refreshes. Used by the weather popover, the Notification
// Center and the lock screen (`bare` drops the card background).
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

Item {
    id: root
    property bool bare: false
    property bool showDaily: true
    readonly property bool hasData: WeatherService.ready
    implicitWidth: 320
    implicitHeight: hasData ? content.implicitHeight + 28 : 200

    function deg(v) { return Math.round(v) + "°" }

    // Sky: clear/cloudy/rain/storm/snow × day/night.
    readonly property var sky: {
        var c = WeatherService.code, d = WeatherService.isDay
        if (!d) return ["#0b1530", "#1d2c55"]
        if (c >= 95) return ["#2f3542", "#57606f"]
        if ((c >= 71 && c <= 77) || c === 85 || c === 86) return ["#7a8ea8", "#b8c6d9"]
        if (c >= 51 && c <= 82) return ["#43556b", "#71839a"]
        if (c >= 2) return ["#4f6e93", "#89a6c8"]
        return ["#2f7fd6", "#6cb4f2"]
    }

    Rectangle {
        anchors.fill: parent
        visible: !root.bare
        radius: Appearance.radiusLg
        gradient: Gradient {
            GradientStop { position: 0; color: root.sky[0] }
            GradientStop { position: 1; color: root.sky[1] }
        }
        Behavior on opacity { NumberAnimation { duration: Appearance.durMed } }
    }

    ColumnLayout {
        anchors.centerIn: parent
        visible: !root.hasData
        spacing: 6
        Icon {
            Layout.alignment: Qt.AlignHCenter
            name: WeatherService.loading ? "progress_activity" : "cloud_off"
            size: 30
            color: "#aaffffff"
            RotationAnimator on rotation { running: WeatherService.loading; from: 0; to: 360; duration: 1000; loops: Animation.Infinite }
        }
        Label {
            Layout.alignment: Qt.AlignHCenter
            text: WeatherService.loading ? "Loading weather…" : "Weather unavailable"
            color: "#aaffffff"
        }
    }

    ColumnLayout {
        id: content
        visible: root.hasData
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 10

        // Header
        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                spacing: -2
                Layout.fillWidth: true
                RowLayout {
                    spacing: 4
                    Label {
                        text: WeatherService.locationName || "Current location"
                        color: "#ffffff"
                        font.weight: Font.DemiBold
                        font.pixelSize: Appearance.fsTitle
                        Layout.fillWidth: true
                    }
                    Icon {
                        visible: WeatherService.loading || WeatherService.stale
                        name: "sync"
                        size: 14
                        color: WeatherService.stale && !WeatherService.loading ? "#ffb4ab" : "#aaffffff"
                        id: syncIcon
                        // Stays visible when stale, so it must not keep a mid-spin angle.
                        RotationAnimator on rotation {
                            running: WeatherService.loading; from: 0; to: 360; duration: 1000; loops: Animation.Infinite
                            onRunningChanged: if (!running) syncIcon.rotation = 0
                        }
                    }
                }
                Label {
                    text: root.deg(WeatherService.temp)
                    color: "#ffffff"
                    font.pixelSize: 48
                    font.weight: Font.Light
                }
            }
            ColumnLayout {
                Layout.alignment: Qt.AlignTop | Qt.AlignRight
                spacing: 2
                Icon {
                    Layout.alignment: Qt.AlignRight
                    name: WeatherService.codeIcon(WeatherService.code, WeatherService.isDay)
                    size: 26
                    fill: 1
                    color: "#ffffff"
                }
                Label {
                    Layout.alignment: Qt.AlignRight
                    text: WeatherService.codeLabel(WeatherService.code)
                    color: "#ffffff"
                    font.pixelSize: Appearance.fsSmall
                    font.weight: Font.Medium
                }
                Label {
                    Layout.alignment: Qt.AlignRight
                    text: "H:" + root.deg(WeatherService.todayMax) + "  L:" + root.deg(WeatherService.todayMin)
                    color: "#ccffffff"
                    font.pixelSize: Appearance.fsSmall
                }
            }
            TapHandler { onTapped: WeatherService.refresh() }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: "#30ffffff" }

        // Hourly
        Row {
            id: hours
            Layout.fillWidth: true
            readonly property real slot: width / WeatherService.hourSlots
            Repeater {
                model: WeatherService.hourlyModel
                delegate: Column {
                    required property var model
                    width: hours.slot
                    spacing: 4
                    Label {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: model.label
                        color: "#ccffffff"
                        font.pixelSize: Appearance.fsCaption
                    }
                    Icon {
                        width: parent.width
                        name: model.kind === "sun" ? WeatherService.sunIcon : WeatherService.codeIcon(model.code, model.isDay === 1)
                        size: 20
                        fill: 1
                        color: model.kind === "sun" ? Appearance.weatherSun : "#ffffff"
                    }
                    Label {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: root.deg(model.temp)
                        color: "#ffffff"
                        font.pixelSize: Appearance.fsSmall
                        font.weight: Font.DemiBold
                    }
                }
            }
        }

        Rectangle { visible: root.showDaily; Layout.fillWidth: true; height: 1; color: "#30ffffff" }

        // Daily
        ColumnLayout {
            visible: root.showDaily
            Layout.fillWidth: true
            spacing: 4
            Repeater {
                model: WeatherService.dailyModel
                delegate: RowLayout {
                    required property var model
                    Layout.fillWidth: true
                    spacing: 8
                    Label { text: model.label; color: "#ffffff"; font.pixelSize: Appearance.fsSmall; Layout.preferredWidth: 34 }
                    Icon {
                        name: WeatherService.codeIcon(model.code, true)
                        size: 17
                        fill: 1
                        color: "#ffffff"
                        Layout.preferredWidth: 22
                    }
                    Label {
                        text: root.deg(model.minTemp)
                        color: "#aaffffff"
                        font.pixelSize: Appearance.fsSmall
                        horizontalAlignment: Text.AlignRight
                        Layout.preferredWidth: 30
                    }
                    Rectangle {
                        id: track
                        Layout.fillWidth: true
                        implicitHeight: 4
                        radius: 2
                        color: "#26ffffff"
                        readonly property real span: Math.max(1, WeatherService.weekMax - WeatherService.weekMin)
                        Rectangle {
                            readonly property real bw: Math.max(8, (model.maxTemp - model.minTemp) / track.span * track.width)
                            width: bw
                            height: parent.height
                            radius: 2
                            // Clamped inside the track (values are rounded upstream so it can't overflow).
                            x: Math.max(0, Math.min((model.minTemp - WeatherService.weekMin) / track.span * track.width, track.width - bw))
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: WeatherService.tempColor(model.minTemp) }
                                GradientStop { position: 1; color: WeatherService.tempColor(model.maxTemp) }
                            }
                            Behavior on x { NumberAnimation { duration: Appearance.durMed } }
                            Behavior on width { NumberAnimation { duration: Appearance.durMed } }
                        }
                    }
                    Label {
                        text: root.deg(model.maxTemp)
                        color: "#ffffff"
                        font.pixelSize: Appearance.fsSmall
                        horizontalAlignment: Text.AlignRight
                        Layout.preferredWidth: 30
                    }
                }
            }
        }
    }
}
