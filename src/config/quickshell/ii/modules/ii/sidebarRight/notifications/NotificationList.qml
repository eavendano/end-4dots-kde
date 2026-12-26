import qs.modules.common
import qs.modules.common.widgets
import qs.services
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Services.Mpris

Item {
    id: root

    NotificationListView { // Scrollable window
        id: listview
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: statusRow.top
        anchors.bottomMargin: 5

        clip: true
        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: Rectangle {
                width: listview.width
                height: listview.height
                radius: Appearance.rounding.normal
            }
        }

        popup: false
    }

    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null

    Loader {
        id: nowPlaying
        anchors.centerIn: listview
        width: listview.width - 12
        height: Math.min(166, listview.height)
        active: Notifications.list.length === 0 && !!root.player && listview.height >= 114
        sourceComponent: Rectangle {
            color: Appearance.colors.colLayer2
            radius: Appearance.rounding.normal
            Image {
                id: cover
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(parent.height - 28, parent.width * 0.31)
                height: width
                source: root.player?.trackArtUrl ?? ""
                asynchronous: true
                sourceSize.width: 320
                fillMode: Image.PreserveAspectCrop
                MaterialSymbol {
                    anchors.centerIn: parent
                    visible: cover.status !== Image.Ready
                    text: "music_note"
                    iconSize: 38
                    color: Appearance.colors.colPrimary
                }
            }
            Column {
                anchors.left: cover.right
                anchors.right: parent.right
                anchors.margins: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5
                StyledText {
                    width: parent.width
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    font.bold: true
                    color: Appearance.colors.colOnLayer0
                    text: root.player?.trackTitle || "Sin título"
                }
                StyledText {
                    width: parent.width
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    color: Appearance.colors.colSubtext
                    text: root.player?.trackArtist || root.player?.identity || ""
                }
                Row {
                    spacing: 8
                    Repeater {
                        model: 3
                        delegate: Rectangle {
                            id: keyButton
                            required property int index
                            width: 38
                            height: 38
                            radius: 19
                            color: index === 1 ? Appearance.colors.colPrimaryContainer : Appearance.colors.colLayer3
                            MaterialSymbol {
                                anchors.centerIn: parent
                                iconSize: 22
                                color: Appearance.colors.colPrimary
                                text: keyButton.index === 0 ? "skip_previous" : keyButton.index === 2 ? "skip_next" : root.player?.isPlaying ? "pause" : "play_arrow"
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (keyButton.index === 0) root.player?.previous()
                                    else if (keyButton.index === 2) root.player?.next()
                                    else root.player?.togglePlaying()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Placeholder when list is empty
    PagePlaceholder {
        shown: Notifications.list.length === 0 && !nowPlaying.active
        icon: "notifications_active"
        description: Translation.tr("Nothing")
        shape: MaterialShape.Shape.Ghostish
        descriptionHorizontalAlignment: Text.AlignHCenter
    }

    ButtonGroup {
        id: statusRow
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }

        NotificationStatusButton {
            Layout.fillWidth: false
            buttonIcon: "notifications_paused"
            toggled: Notifications.silent
            onClicked: () => {
                Notifications.silent = !Notifications.silent;
            }
        }
        NotificationStatusButton {
            enabled: false
            Layout.fillWidth: true
            buttonText: Translation.tr("%1 notifications").arg(Notifications.list.length)
        }
        NotificationStatusButton {
            Layout.fillWidth: false
            buttonIcon: "delete_sweep"
            onClicked: () => {
                Notifications.discardAllNotifications()
            }
        }
    }
}