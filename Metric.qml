import QtQuick
import qs.Commons
import qs.Commons as Commons
Rectangle {
  property string label: ""
  property string value: "—"
  property string detail: ""
  property color tone: Commons.Color.popups.text
  color: Util.alpha(Commons.Color.popups.text, 0.04)
  radius: Style.space(6)
  implicitHeight: Math.max(Style.space(52), metricColumn.implicitHeight + Style.space(14))
  Column {
    id: metricColumn
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.leftMargin: Style.space(7)
    anchors.rightMargin: Style.space(7)
    spacing: Style.space(2)
    WeatherText {
      width: parent.width
      text: label
      color: Util.alpha(Commons.Color.popups.text, .62)
      font.pixelSize: Style.font.caption
      font.letterSpacing: 0.4
      fontSizeMode: Text.HorizontalFit
      minimumPixelSize: Math.max(8, Style.font.caption - 2)
    }
    WeatherText {
      width: parent.width
      text: value
      color: tone
      font.pixelSize: Style.font.title
      font.bold: true
      fontSizeMode: Text.HorizontalFit
      minimumPixelSize: Style.font.bodySmall
    }
    WeatherText {
      width: parent.width
      text: detail
      color: Util.alpha(Commons.Color.popups.text, .62)
      font.pixelSize: Style.font.caption
      fontSizeMode: Text.HorizontalFit
      minimumPixelSize: Math.max(7, Style.font.caption - 3)
    }
  }
}
