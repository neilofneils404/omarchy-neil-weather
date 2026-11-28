import QtQuick
import qs.Commons
import qs.Commons as Commons
Rectangle {
  property string label: ""
  property string value: "—"
  property string detail: ""
  property color tone: Commons.Color.foreground
  color: Util.alpha(Commons.Color.foreground, 0.04)
  radius: Style.space(8)
  implicitHeight: Math.max(Style.space(78), metricColumn.implicitHeight + Style.space(24))
  Column {
    id: metricColumn
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: Style.space(12)
    spacing: Style.space(5)
    WeatherText { width: parent.width; text: label; color: Util.alpha(Commons.Color.foreground, .62); font.pixelSize: Style.font.caption }
    WeatherText { width: parent.width; text: value; color: tone; font.pixelSize: Style.font.title; font.bold: true }
    WeatherText { width: parent.width; text: detail; color: Util.alpha(Commons.Color.foreground, .62); font.pixelSize: Style.font.caption }
  }
}
