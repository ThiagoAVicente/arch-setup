import QtQuick
import QtQuick.Layouts
import "." as Root

// This session's notifications, the ones missed during do not disturb marked
Root.Drawer {
    id: centre
    cardW: 520
    buttonFor: screen => Root.State.clickedBell
        ?? Root.State.bells.find(b => b.visible && b.barScreen === screen) ?? null
    // Seen once looked at: they keep their mark until the drawer closes
    onVisibleChanged: if (!visible) Root.NotifLog.markSeen()

    body: Item {
        // As tall as what is in it, up to the cap
        readonly property int wanted: Math.min(560, header.height + 16 + Math.max(48, list.contentHeight))
        onWantedChanged: centre.cardH = wanted
        Component.onCompleted: centre.cardH = wanted

        Root.DrawerHeader {
            id: header
            anchors { top: parent.top; left: parent.left; right: parent.right }
            title: "Notifications"
            Root.TextButton {
                text: "Do not disturb"
                on: Root.State.notificationsMuted
                onClicked: Root.State.notificationsMuted = !Root.State.notificationsMuted
            }
            Root.TextButton {
                visible: Root.NotifLog.entries.length > 0
                text: "Clear"
                onClicked: Root.NotifLog.clear()
            }
        }

        ListView {
            id: list
            anchors { top: header.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; topMargin: 8; bottomMargin: 8 }
            clip: true
            spacing: 2
            model: Root.NotifLog.entries
            boundsBehavior: Flickable.StopAtBounds

            delegate: Item {
                id: row
                required property var modelData
                width: ListView.view.width
                height: texts.implicitHeight + 22

                HoverHandler { id: hover }
                Rectangle {
                    anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                    radius: Root.Theme.radiusMd
                    color: Root.Theme.ink(hover.hovered ? 0.08 : row.modelData.missed ? 0.05 : 0)
                }
                Rectangle {
                    visible: row.modelData.missed
                    anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                    width: 2
                    height: 24
                    radius: 1
                    color: Root.Accent.color
                }
                Image {
                    id: icon
                    anchors { left: parent.left; leftMargin: 22; top: parent.top; topMargin: 13 }
                    width: 24; height: 24
                    sourceSize: Qt.size(48, 48)
                    source: row.modelData.icon
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }
                Text {
                    visible: icon.status !== Image.Ready
                    anchors.centerIn: icon
                    text: "󰂚"
                    color: Root.Theme.muted
                    font { pixelSize: Root.Theme.iconSize; family: Root.Theme.fontIcon }
                }
                Column {
                    id: texts
                    anchors { left: icon.right; right: parent.right; top: parent.top; leftMargin: 14; rightMargin: 20; topMargin: 11 }
                    spacing: 3
                    RowLayout {
                        width: parent.width
                        height: 14
                        Text {
                            Layout.fillWidth: true
                            text: row.modelData.app
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: row.modelData.critical ? Root.Theme.critical : Root.Theme.muted
                            font { pixelSize: Root.Theme.textSm; family: Root.Theme.fontUi }
                        }
                        Text {
                            visible: !hover.hovered
                            readonly property var when: new Date(row.modelData.time)
                            text: Qt.formatDateTime(when, when.toDateString() === new Date().toDateString() ? "HH:mm" : "dd/MM HH:mm")
                            color: Root.Theme.muted
                            font { pixelSize: Root.Theme.textSm; family: Root.Theme.fontUi }
                        }
                        Root.TextButton {
                            visible: hover.hovered
                            implicitHeight: 14
                            text: "󰅖"
                            onClicked: Root.NotifLog.remove(row.modelData.time)
                        }
                    }
                    Text {
                        width: parent.width
                        visible: text !== ""
                        text: row.modelData.summary
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Root.Theme.text
                        font { pixelSize: Root.Theme.textMd; weight: Font.DemiBold; family: Root.Theme.fontUi }
                    }
                    Text {
                        width: parent.width
                        visible: text !== ""
                        text: row.modelData.body
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        maximumLineCount: 4
                        elide: Text.ElideRight
                        color: Root.Theme.subtext
                        font { pixelSize: Root.Theme.textSm; family: Root.Theme.fontUi }
                    }
                }
            }
        }
        Text {
            anchors.centerIn: list
            visible: list.count === 0
            text: "No notifications"
            color: Root.Theme.muted
            font { pixelSize: Root.Theme.textMd; family: Root.Theme.fontUi }
        }
    }
}
