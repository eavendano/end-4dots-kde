import QtQuick
import Quickshell.Services.Mpris
import qs.modules.common
import qs.modules.common.widgets

Flickable {
    id: page
    clip: true
    contentWidth: width
    contentHeight: players.height + 28
    boundsBehavior: Flickable.StopAtBounds

    StyledText {
        anchors.centerIn: parent
        visible: list.count === 0
        color: Appearance.colors.colSubtext
        text: "Sin reproducción multimedia"
    }

    Column {
        id: players
        x: 14
        y: 14
        width: page.width - 28
        spacing: 14
        Repeater {
            id: list
            model: Mpris.players.values
            delegate: Rectangle {
                id: tile
                required property var modelData
                width: players.width
                height: info.height + 36
                radius: Appearance.rounding.normal
                color: Appearance.colors.colLayer2
                Column {
                    id: info
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 18
                    width: parent.width - 36
                    spacing: 10
                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(info.width, 250)
                        height: width
                        source: tile.modelData?.trackArtUrl ?? ""
                        sourceSize.width: 500
                        asynchronous: true
                        fillMode: Image.PreserveAspectFit
                        visible: status === Image.Ready
                    }
                    StyledText {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: 19
                        font.bold: true
                        elide: Text.ElideRight
                        color: Appearance.colors.colOnLayer0
                        text: tile.modelData?.trackTitle || "Sin título"
                    }
                    StyledText {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        color: Appearance.colors.colSubtext
                        text: tile.modelData?.trackArtist || tile.modelData?.identity || ""
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 14
                        Repeater {
                            model: 3
                            delegate: Rectangle {
                                required property int index
                                width: 48
                                height: 48
                                radius: 24
                                color: index === 1 ? Appearance.colors.colPrimaryContainer : Appearance.colors.colLayer3
                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    iconSize: 26
                                    color: parent.index === 1 ? Appearance.m3colors.m3onPrimaryContainer : Appearance.colors.colPrimary
                                    text: parent.index === 0 ? "skip_previous" : parent.index === 2 ? "skip_next" : tile.modelData?.isPlaying ? "pause" : "play_arrow"
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (parent.index === 0) tile.modelData?.previous()
                                        else if (parent.index === 2) tile.modelData?.next()
                                        else tile.modelData?.togglePlaying()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
