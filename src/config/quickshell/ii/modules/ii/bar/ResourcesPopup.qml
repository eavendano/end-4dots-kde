import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell.Io

StyledPopup {
    id: root

    // Helper function to format KB to GB
    function formatKB(kb) {
        return (kb / (1024 * 1024)).toFixed(1) + " GB";
    }

    Row {
        anchors.centerIn: parent
        spacing: 12

        Column {
            anchors.top: parent.top
            spacing: 8

            StyledPopupHeaderRow {
                icon: "memory"
                label: "RAM"
            }
            Column {
                spacing: 4
                StyledPopupValueRow {
                    icon: "clock_loader_60"
                    label: Translation.tr("Used:")
                    value: root.formatKB(ResourceUsage.memoryUsed)
                }
                StyledPopupValueRow {
                    icon: "check_circle"
                    label: Translation.tr("Free:")
                    value: root.formatKB(ResourceUsage.memoryFree)
                }
                StyledPopupValueRow {
                    icon: "empty_dashboard"
                    label: Translation.tr("Total:")
                    value: root.formatKB(ResourceUsage.memoryTotal)
                }
            }
        }

        Column {
            visible: ResourceUsage.swapTotal > 0
            anchors.top: parent.top
            spacing: 8

            StyledPopupHeaderRow {
                icon: "swap_horiz"
                label: "Swap"
            }
            Column {
                spacing: 4
                StyledPopupValueRow {
                    icon: "clock_loader_60"
                    label: Translation.tr("Used:")
                    value: root.formatKB(ResourceUsage.swapUsed)
                }
                StyledPopupValueRow {
                    icon: "check_circle"
                    label: Translation.tr("Free:")
                    value: root.formatKB(ResourceUsage.swapFree)
                }
                StyledPopupValueRow {
                    icon: "empty_dashboard"
                    label: Translation.tr("Total:")
                    value: root.formatKB(ResourceUsage.swapTotal)
                }
            }
        }

        Column {
            anchors.top: parent.top
            spacing: 8

            StyledPopupHeaderRow {
                icon: "planner_review"
                label: "CPU"
            }
            Column {
                spacing: 4
                StyledPopupValueRow {
                    icon: "bolt"
                    label: Translation.tr("Load:")
                    value: `${Math.round(ResourceUsage.cpuUsage * 100)}%`
                }
            }
        }

        Column {
            id: graphics
            anchors.top: parent.top
            spacing: 8
            property var readings: []
            function number(i, scale, decimals, suffix) {
                const raw = readings[i]
                return raw && isFinite(Number(raw)) ? (Number(raw) / scale).toFixed(decimals) + suffix : "—"
            }
            Timer {
                interval: 3000
                repeat: true
                triggeredOnStart: true
                running: root.active
                onTriggered: if (!query.running) query.running = true
            }
            Process {
                id: query
                command: ["nvidia-smi", "-i", "0", "--query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu,power.draw", "--format=csv,noheader,nounits"]
                stdout: StdioCollector {
                    onStreamFinished: graphics.readings = text.trim().split(",").map(v => v.trim())
                }
                onExited: (code) => { if (code !== 0) graphics.readings = [] }
            }
            StyledPopupHeaderRow {
                icon: "developer_board"
                label: "GPU · RTX 3090"
            }
            Column {
                spacing: 4
                StyledPopupValueRow {
                    icon: "bolt"
                    label: "Carga:"
                    value: graphics.number(0, 1, 0, "%") + " · " + graphics.number(4, 1, 0, " W")
                }
                StyledPopupValueRow {
                    icon: "memory"
                    label: "VRAM:"
                    value: graphics.number(1, 1024, 1, "") + " / " + graphics.number(2, 1024, 1, " GiB")
                }
                StyledPopupValueRow {
                    icon: "thermostat"
                    label: "Temp.:"
                    value: graphics.number(3, 1, 0, " °C")
                }
            }
        }
    }
}
