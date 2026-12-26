import QtQuick
import qs
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Flickable {
    id: page
    clip: true
    contentWidth: width
    contentHeight: stack.height + 32
    boundsBehavior: Flickable.StopAtBounds
    property var metrics: ({})
    readonly property var disk: metrics.disk ?? []
    readonly property var gpu: metrics.gpu ?? []
    property var gpuHistory: []
    function gib(kib) { return (kib / 1048576).toFixed(1) }
    function usage(used, total) { return gib(used) + " / " + gib(total) + " GiB" }
    function temp(v) { return v == null ? "— °C" : Math.round(v) + " °C" }
    function speed(v) {
        if (v == null) return "—"
        return v >= 1048576 ? (v/1048576).toFixed(1) + " MiB/s" : (v/1024).toFixed(1) + " KiB/s"
    }
    function pair(v, a, b) {
        return a + " " + speed(v?.[0]) + "    ·    " + b + " " + speed(v?.[1])
    }
    Process {
        command: ["python3", Quickshell.shellPath("scripts/eavendano/metrics.py")]
        running: page.visible && GlobalStates.sidebarLeftOpen
        stdout: SplitParser {
            onRead: (line) => {
                try {
                    page.metrics = JSON.parse(line)
                    if (page.gpu[0] != null)
                        page.gpuHistory = [...page.gpuHistory, page.gpu[0]/100].slice(-60)
                } catch (error) { console.warn("II metrics", error) }
            }
        }
    }

    component Metric: Rectangle {
        id: card
        property string label
        property string detail
        property real fraction: -1
        property string symbol
        property string extra
        property color tint: Appearance.colors.colPrimary
        property var samples: []
        property color accent: fraction > 0.85 ? Appearance.m3colors.m3error : tint
        width: parent.width
        height: (chart.visible ? 134 : 86) + (extra.length ? 22 : 0)
        color: Appearance.colors.colLayer2
        radius: Appearance.rounding.normal
        MaterialSymbol {
            x: 14
            y: 12
            text: card.symbol
            iconSize: 22
            color: card.accent
        }
        StyledText {
            x: 44
            y: 13
            text: card.label
            font.bold: true
            font.pixelSize: 17
            color: Appearance.colors.colOnLayer0
        }
        StyledText {
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 12
            text: card.fraction < 0 ? "" : Math.round(card.fraction * 100) + "%"
            color: card.accent
            font.pixelSize: 20
        }
        StyledText {
            x: 16
            y: 42
            width: parent.width - 32
            elide: Text.ElideRight
            text: card.detail
            color: Appearance.colors.colSubtext
        }
        StyledText {
            x: 16
            y: 62
            width: parent.width - 32
            elide: Text.ElideRight
            text: card.extra
            color: Appearance.colors.colSubtext
        }
        Canvas {
            id: chart
            x: 16
            y: card.extra.length ? 88 : 66
            width: parent.width - 32
            height: 42
            visible: dataPoints.length > 1
            property var dataPoints: card.samples
            property color ink: card.accent
            onDataPointsChanged: requestPaint()
            onInkChanged: requestPaint()
            onVisibleChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.strokeStyle = ink
                ctx.lineWidth = 2
                ctx.beginPath()
                for (let i = 0; i < dataPoints.length; i++) {
                    const px = i * width / Math.max(1, dataPoints.length - 1)
                    const py = 2 + (height - 4) * (1 - dataPoints[i])
                    if (i === 0) ctx.moveTo(px, py)
                    else ctx.lineTo(px, py)
                }
                ctx.stroke()
                ctx.lineTo(width, height)
                ctx.lineTo(0, height)
                ctx.closePath()
                const gradient = ctx.createLinearGradient(0, 0, 0, height)
                gradient.addColorStop(0, Qt.rgba(ink.r, ink.g, ink.b, 0.5))
                gradient.addColorStop(1, Qt.rgba(ink.r, ink.g, ink.b, 0.02))
                ctx.fillStyle = gradient
                ctx.fill()
            }
        }
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 11
            visible: card.fraction >= 0
            x: 16
            width: parent.width - 32
            height: 6
            radius: 3
            color: Appearance.colors.colLayer3
            Rectangle {
                height: parent.height
                width: parent.width * Math.max(0, Math.min(1, card.fraction))
                radius: 3
                color: card.accent
            }
        }
    }

    Column {
        id: stack
        x: 14
        y: 16
        width: page.width - 28
        spacing: 12
        Metric {
            label: "CPU"
            symbol: "memory"
            detail: page.temp(page.metrics.cpuTemp) + "   ·   " + (page.metrics.ghz ? page.metrics.ghz.toFixed(2) + " GHz promedio" : "Frecuencia no disponible")
            fraction: ResourceUsage.cpuUsage
            samples: ResourceUsage.cpuUsageHistory
        }
        Metric {
            label: "RAM"
            symbol: "memory_alt"
            detail: page.usage(ResourceUsage.memoryUsed, ResourceUsage.memoryTotal) + "   ·   " + page.gib(ResourceUsage.memoryFree) + " GiB disponibles"
            fraction: ResourceUsage.memoryUsedPercentage
            samples: ResourceUsage.memoryUsageHistory
            tint: Appearance.m3colors.m3secondary
        }
        Metric {
            label: "RTX 3090"
            symbol: "developer_board"
            detail: page.gpu.length ? page.temp(page.gpu[1]) + "   ·   " + (page.gpu[4] == null ? "Potencia no disponible" : Math.round(page.gpu[4]) + " W") : "Sin datos de nvidia-smi"
            fraction: page.gpu[0] == null ? -1 : page.gpu[0]/100
            samples: page.gpuHistory
        }
        Metric {
            label: "VRAM"
            symbol: "view_in_ar"
            visible: page.gpu[2] != null && page.gpu[3] > 0
            detail: visible ? page.usage(page.gpu[2]*1024, page.gpu[3]*1024) : ""
            fraction: visible ? page.gpu[2]/page.gpu[3] : -1
            tint: Appearance.m3colors.m3secondary
        }
        Metric {
            label: "NVMe · Btrfs"
            symbol: "storage"
            detail: page.disk.length ? page.gib(page.disk[2]) + " GiB libres de " + page.gib(page.disk[0]) + "   ·   " + page.temp(page.metrics.nvmeTemp) : "Consultando disco…"
            extra: page.pair(page.metrics.io, "Lectura", "Escritura")
            fraction: page.disk.length ? page.disk[1]/page.disk[0] : -1
        }
        Metric {
            label: "Red"
            symbol: "swap_vert"
            detail: page.pair(page.metrics.net, "↓", "↑")
        }
        Metric {
            label: "Swap"
            symbol: "swap_horiz"
            detail: page.usage(ResourceUsage.swapUsed, ResourceUsage.swapTotal)
            fraction: ResourceUsage.swapUsedPercentage
            samples: ResourceUsage.swapUsageHistory
            visible: ResourceUsage.swapUsedPercentage >= 0.005
        }
        Rectangle {
            width: stack.width
            height: rows.height + 32
            radius: Appearance.rounding.normal
            color: Appearance.colors.colLayer2
            Column {
                id: rows
                x: 16
                y: 16
                width: parent.width - 32
                spacing: 10
                StyledText {
                    text: "5 procesos con mayor RAM · RSS"
                    font.bold: true
                    color: Appearance.colors.colOnLayer0
                }
                Repeater {
                    model: page.metrics.top ?? []
                    delegate: Item {
                        id: entry
                        required property var modelData
                        width: rows.width
                        height: 22
                        StyledText {
                            width: parent.width - 110
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            text: entry.modelData[1] + "  ·  " + entry.modelData[2]
                            color: Appearance.colors.colSubtext
                        }
                        StyledText {
                            anchors.right: parent.right
                            text: Math.round(entry.modelData[0]/1024) + " MiB"
                            color: Appearance.colors.colPrimary
                        }
                    }
                }
            }
        }
    }
}
