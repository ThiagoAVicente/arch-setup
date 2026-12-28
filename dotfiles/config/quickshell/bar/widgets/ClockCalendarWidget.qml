import QtQuick
import QtQuick.Layouts
import "../.." as Root

Item {
    id: root

    property bool vertical: false

    implicitWidth: vertical ? 30 : row.implicitWidth
    implicitHeight: vertical ? vCol.implicitHeight + 10 : 36

    property var _time: new Date()
    // Triggers the vertical minute-flip on change
    property string _vFmt: Qt.formatTime(root._time, "mm")
    on_VFmtChanged: if (vertical) vClockAnim.restart()

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root._time = new Date()
    }

    // ── Horizontal layout ─────────────────────────────────────────────────
    RowLayout {
        id: row
        visible: !root.vertical
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        // ── Clock ────────────────────────────────────────────────────────
        Text {
            id: timeText
            Layout.alignment: Qt.AlignVCenter
            Layout.leftMargin: 4
            font.family: Root.Theme.fontUi
            font.features: Root.Theme.tabular
            font.pixelSize: Root.Theme.textMd
            font.weight: Font.DemiBold
            color: Root.Theme.barText

            property string _fmt: Qt.formatTime(root._time, "HH:mm")
            text: _fmt

            on_FmtChanged: minuteFlip.restart()

            SequentialAnimation {
                id: minuteFlip
                ParallelAnimation {
                    NumberAnimation { target: timeText; property: "opacity"; to: 0.65; duration: 80;  easing.type: Easing.InCubic }
                    NumberAnimation { target: timeText; property: "scale";   to: 0.96; duration: 80;  easing.type: Easing.InCubic }
                }
                ParallelAnimation {
                    NumberAnimation { target: timeText; property: "opacity"; to: 1.0;  duration: 200; easing.type: Easing.OutCubic }
                    NumberAnimation { target: timeText; property: "scale";   to: 1.0;  duration: 250; easing.type: Easing.OutCubic }
                }
            }
        }

        // ── Date ─────────────────────────────────────────────────────────
        Text {
            Layout.alignment: Qt.AlignVCenter
            Layout.leftMargin: 10
            text: Qt.formatDate(root._time, "ddd d MMM")
            font.family: Root.Theme.fontUi
            font.features: Root.Theme.tabular
            font.pixelSize: Root.Theme.textMd
            color: Root.Theme.barSubtext
        }
    }

    // ── Vertical layout — hour over minute, then day over month ────────────
    Column {
        id: vCol
        visible: root.vertical
        anchors.centerIn: parent
        spacing: 1

        Text {
            id: vHour
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root._time, "HH")
            font.family: Root.Theme.fontUi
            font.features: Root.Theme.tabular
            font.pixelSize: Root.Theme.textMd
            font.weight: Font.DemiBold
            color: Root.Theme.barText
        }

        Text {
            id: vMinute
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root._time, "mm")
            font.family: Root.Theme.fontUi
            font.features: Root.Theme.tabular
            font.pixelSize: Root.Theme.textMd
            font.weight: Font.DemiBold
            color: Root.Theme.barText
        }

        Item { width: 1; height: 6 }

        // Date: day over month, same muted style as the horizontal one
        Repeater {
            model: ["ddd", "d", "MMM"]
            Text {
                required property string modelData
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(root._time, modelData)
                font.family: Root.Theme.fontUi
                font.features: Root.Theme.tabular
                font.pixelSize: Root.Theme.textMd
                color: Root.Theme.barSubtext
            }
        }
    }

    // Minute-flip animation for vertical mode — both hour and minute dip
    SequentialAnimation {
        id: vClockAnim
        ParallelAnimation {
            NumberAnimation { target: vHour;   property: "opacity"; to: 0.65; duration: 80;  easing.type: Easing.InCubic }
            NumberAnimation { target: vHour;   property: "scale";   to: 0.96; duration: 80;  easing.type: Easing.InCubic }
            NumberAnimation { target: vMinute; property: "opacity"; to: 0.65; duration: 80;  easing.type: Easing.InCubic }
            NumberAnimation { target: vMinute; property: "scale";   to: 0.96; duration: 80;  easing.type: Easing.InCubic }
        }
        ParallelAnimation {
            NumberAnimation { target: vHour;   property: "opacity"; to: 1.0;  duration: 200; easing.type: Easing.OutCubic }
            NumberAnimation { target: vHour;   property: "scale";   to: 1.0;  duration: 250; easing.type: Easing.OutCubic }
            NumberAnimation { target: vMinute; property: "opacity"; to: 1.0;  duration: 200; easing.type: Easing.OutCubic }
            NumberAnimation { target: vMinute; property: "scale";   to: 1.0;  duration: 250; easing.type: Easing.OutCubic }
        }
    }
}
