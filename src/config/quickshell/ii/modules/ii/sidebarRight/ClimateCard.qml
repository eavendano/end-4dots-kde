import QtQuick
import qs.modules.common
import qs.modules.common.widgets
import qs.services

Column {
    id: card
    function refreshWeather() { Weather.getData() }
    readonly property var report: Weather.data
    spacing: 4
    StyledText {
        width: parent.width
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.bold: true
        color: Appearance.colors.colPrimary
        text: card.report?.lastRefresh ? card.report.city + "   ·   " + card.report.temp : "Clima sin datos"
    }
    StyledText {
        width: parent.width
        elide: Text.ElideRight
        color: Appearance.colors.colSubtext
        text: card.report?.lastRefresh ? "Sensación " + card.report.tempFeelsLike + "   ·   Humedad " + card.report.humidity + "   ·   " + card.report.wind : "Pulsa para actualizar"
    }
}
