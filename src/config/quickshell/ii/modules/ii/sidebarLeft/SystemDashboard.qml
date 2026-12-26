import QtQuick
import QtQuick.Window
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
    property var disk: []
    property var gpu: []
    function gib(kib) { return (kib / 1048576).toFixed(1) }
    function usage(used, total) { return gib(used) + " / " + gib(total) + " GiB" }

    Process {
        id: diskRead
        command: ["df", "-k", "--output=size,used,avail", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim().split("\n").pop().trim().split(/\s+/).map(Number)
                page.disk = v.length === 3 && v.every(Number.isFinite) && v[0] > 0 ? v : []
            }
        }
    }
    Process {
        id: gpuRead
        command: ["sh", "-c", "command -v nvidia-smi >/dev/null && nvidia-smi -i 0 --query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total --format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim().split(",").map(Number)
                page.gpu = v.length === 4 && v.every(Number.isFinite) && v[3] > 0 ? v : []
            }
        }
    }
    Timer {
        running: page.visible && page.Window.window?.visible === true
        triggeredOnStart: true
        repeat: true
        interval: 30000
        onTriggered: diskRead.running = true
    }
    Timer {
        running: page.visible && page.Window.window?.visible === true
        triggeredOnStart: true
        repeat: true
        interval: 5000
        onTriggered: gpuRead.running = true
    }

    component Metric: Rectangle {
        id: card
        property string label
        property string detail
        property real fraction
        property var samples: []
        property color accent: Appearance.colors.colPrimary
        width: parent.width
        height: chart.visible ? 144 : 96
        color: Appearance.colors.colLayer2
        radius: Appearance.rounding.normal
        StyledText {
            x: 16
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
            text: card.fraction < 0 ? "—" : Math.round(card.fraction * 100) + "%"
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
        Canvas {
            id: chart
            x: 16
            y: 70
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
            }
        }
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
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
            detail: "Uso del procesador"
            fraction: ResourceUsage.cpuUsage
            samples: ResourceUsage.cpuUsageHistory
        }
        Metric {
            label: "RAM"
            detail: page.usage(ResourceUsage.memoryUsed, ResourceUsage.memoryTotal)
            fraction: ResourceUsage.memoryUsedPercentage
            samples: ResourceUsage.memoryUsageHistory
            accent: Appearance.m3colors.m3secondary
        }
        Metric {
            label: "RTX 3090"
            detail: page.gpu.length ? page.gpu[1] + " °C   ·   VRAM " + page.usage(page.gpu[2]*1024, page.gpu[3]*1024) : "Sin datos de nvidia-smi"
            fraction: page.gpu.length ? page.gpu[0]/100 : -1
        }
        Metric {
            label: "Almacenamiento"
            detail: page.disk.length ? "Btrfs   ·   " + page.gib(page.disk[2]) + " GiB libres de " + page.gib(page.disk[0]) : "Sin datos"
            fraction: page.disk.length ? page.disk[1]/page.disk[0] : -1
        }
        Metric {
            label: "Swap"
            detail: ResourceUsage.swapTotal ? page.usage(ResourceUsage.swapUsed, ResourceUsage.swapTotal) : "Desactivada"
            fraction: ResourceUsage.swapUsedPercentage
            samples: ResourceUsage.swapUsageHistory
            visible: ResourceUsage.swapTotal > 0
            accent: Appearance.m3colors.m3secondary
        }
    }
}
