import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

Item {
  id: view

  property var weather
  readonly property var root: weather
  readonly property color ink: Commons.Color.popups.text
  readonly property color muted: Util.alpha(ink, .62)
  readonly property var labelLocale: Qt.locale(Commons.I18n.formatLocale)

  implicitHeight: content.implicitHeight

  function resetScroll() {
    scroller.contentY = 0
  }

  function scrollBy(delta) {
    var maxY = Math.max(0, scroller.contentHeight - scroller.height)
    scroller.contentY = Math.max(0, Math.min(maxY, scroller.contentY + delta))
  }

  Flickable {
    id: scroller
    anchors.fill: parent
    contentWidth: width
    contentHeight: content.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height

    WheelScroll {
      flickable: scroller
    }

    Column {
      id: content
      width: parent.width
      spacing: Style.space(8)

      // Header: location, date, refresh on one compact line.
      Item {
        width: parent.width
        height: Math.max(refreshBtn.height, headerMeta.implicitHeight)

        Row {
          id: headerMeta
          anchors.left: parent.left
          anchors.right: refreshBtn.left
          anchors.rightMargin: Style.space(10)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(6)

          WeatherText {
            id: locationText
            width: Math.min(implicitWidth, Math.max(Style.space(80), headerMeta.width - dateSep.implicitWidth - dateText.implicitWidth - headerMeta.spacing * 2))
            text: "WEATHER / " + (root.report.location || "Local weather").toUpperCase()
            font.pixelSize: Style.font.caption
            font.letterSpacing: 1.5
            font.bold: true
            color: Commons.Color.accent
          }
          WeatherText {
            id: dateSep
            text: "·"
            font.pixelSize: Style.font.caption
            color: view.muted
          }
          WeatherText {
            id: dateText
            width: Math.min(implicitWidth, Math.max(0, headerMeta.width - locationText.width - dateSep.implicitWidth - headerMeta.spacing * 2))
            text: root.report.localDate
              ? new Date(root.report.localDate + "T12:00:00").toLocaleDateString(view.labelLocale, "dddd, MMMM d")
              : "Your daily outlook"
            font.pixelSize: Style.font.caption
            color: view.muted
          }
        }

        Rectangle {
          id: refreshBtn
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          width: Math.max(Style.space(76), refreshLabel.implicitWidth + Style.space(16))
          height: Style.space(24)
          radius: Style.space(5)
          color: refreshMouse.containsMouse ? Util.alpha(Commons.Color.accent, .15) : Util.alpha(view.ink, .06)
          Behavior on color { ColorAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }

          WeatherText {
            id: refreshLabel
            anchors.centerIn: parent
            text: root.loading ? "Updating…" : "↻ Refresh"
            font.pixelSize: Style.font.caption
          }
          MouseArea {
            id: refreshMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.refresh(true)
          }
        }
      }

      // Alerts: only while NWS has one out for this place. One line until
      // opened, so a long-running advisory never crowds the forecast.
      Rectangle {
        id: banner
        visible: root.alerts.length > 0
        width: parent.width
        height: visible ? bannerColumn.implicitHeight + Style.space(14) : 0
        radius: Style.space(8)
        readonly property color tone: Model.alertUrgent(root.alert) ? Commons.Color.urgent : Commons.Color.accent
        color: Util.alpha(tone, bannerMouse.containsMouse && !root.alertOpen ? .16 : .1)
        border.color: Util.alpha(tone, .45)
        Behavior on color { ColorAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }

        Column {
          id: bannerColumn
          x: Style.space(10)
          y: Style.space(7)
          width: parent.width - Style.space(20)
          spacing: Style.space(6)

          Item {
            width: parent.width
            height: Math.max(Style.space(26), bannerHeaderCol.implicitHeight)

            WeatherText {
              id: alertGlyph
              width: Style.space(22)
              anchors.verticalCenter: parent.verticalCenter
              horizontalAlignment: Text.AlignHCenter
              text: root.alert ? Model.alertIcon(root.alert.event) : ""
              font.pixelSize: Style.space(17)
              color: banner.tone
            }
            Column {
              id: bannerHeaderCol
              anchors.left: alertGlyph.right
              anchors.leftMargin: Style.space(8)
              anchors.right: alertMore.left
              anchors.rightMargin: Style.space(8)
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(2)

              WeatherText {
                width: parent.width
                text: root.alert ? root.alert.event.toUpperCase() : ""
                font.pixelSize: Style.font.caption
                font.letterSpacing: 1.2
                font.bold: true
                color: banner.tone
              }
              WeatherText {
                width: parent.width
                text: root.alert ? [root.alertUntil(root.alert), root.alert.sender].filter(function(s) { return s }).join(" · ") : ""
                font.pixelSize: Style.font.caption
                color: view.muted
              }
            }
            WeatherText {
              id: alertMore
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              text: (root.alerts.length > 1 ? (root.alertIndex + 1) + "/" + root.alerts.length + " · " : "")
                + (root.alertOpen ? "Hide ⌃" : "Details ⌄")
              font.pixelSize: Style.font.caption
              color: view.muted
            }
            MouseArea {
              id: bannerMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.alertOpen = !root.alertOpen
            }
          }

          // Every active alert, when there is more than one to choose from.
          Flow {
            visible: root.alertOpen && root.alerts.length > 1
            width: parent.width
            spacing: Style.space(5)

            Repeater {
              model: root.alertOpen ? root.alerts : []

              Rectangle {
                id: chip
                required property var modelData
                required property int index
                readonly property bool current: index === root.alertIndex
                readonly property color tone: Model.alertUrgent(modelData) ? Commons.Color.urgent : Commons.Color.accent
                width: Math.min(bannerColumn.width, chipText.implicitWidth + Style.space(12))
                height: Style.space(22)
                radius: Style.space(5)
                color: current ? Util.alpha(tone, .2) : Util.alpha(view.ink, chipMouse.containsMouse ? .08 : .04)
                border.width: current ? 1 : 0
                border.color: Util.alpha(tone, .55)

                WeatherText {
                  id: chipText
                  anchors.centerIn: parent
                  width: Math.min(implicitWidth, parent.width - Style.space(12))
                  text: Model.alertIcon(chip.modelData.event) + "  " + chip.modelData.event
                  font.pixelSize: Style.font.caption
                  color: chip.current ? chip.tone : view.ink
                }
                MouseArea {
                  id: chipMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.alertIndex = chip.index
                }
              }
            }
          }

          WeatherText {
            visible: root.alertOpen && text !== ""
            width: parent.width
            text: root.alert ? (root.alert.description || (root.alert.headline && root.alert.headline !== root.alert.event ? root.alert.headline : "")) : ""
            wrapMode: Text.Wrap
            maximumLineCount: 8
            font.pixelSize: Style.font.caption
            lineHeight: 1.15
          }
          WeatherText {
            visible: root.alertOpen && text !== ""
            width: parent.width
            text: root.alert ? root.alert.instruction : ""
            wrapMode: Text.Wrap
            maximumLineCount: 5
            font.pixelSize: Style.font.caption
            font.bold: true
            lineHeight: 1.15
          }
        }
      }

      // Hero: current conditions and today's full-day range.
      Rectangle {
        width: parent.width
        height: Math.max(Style.space(82), Math.max(heroLeft.implicitHeight, heroRight.implicitHeight) + Style.space(16))
        radius: Style.space(10)
        border.color: Util.alpha(Commons.Color.accent, .2)
        gradient: Gradient {
          GradientStop { position: 0; color: Util.alpha(Commons.Color.accent, .12) }
          GradientStop { position: 1; color: Util.alpha(view.ink, .025) }
        }

        Column {
          id: heroLeft
          width: parent.width * .57 - Style.space(14)
          anchors.left: parent.left
          anchors.leftMargin: Style.space(14)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(2)

          WeatherText {
            text: root.report.stale ? "LAST KNOWN CONDITIONS" : "RIGHT NOW"
            color: view.muted
            font.pixelSize: Style.font.caption
            font.letterSpacing: 1.5
          }
          Row {
            width: parent.width
            spacing: Style.space(10)

            WeatherText {
              id: heroGlyph
              anchors.verticalCenter: parent.verticalCenter
              text: root.icon(root.current.weather_code, root.current.is_day)
              font.pixelSize: Style.space(30)
              color: Commons.Color.accent
            }
            WeatherText {
              anchors.verticalCenter: parent.verticalCenter
              width: Math.max(0, parent.width - heroGlyph.implicitWidth - parent.spacing)
              fontSizeMode: Text.HorizontalFit
              minimumPixelSize: Style.space(24)
              text: root.number(root.current.temperature_2m)
                ? root.temp(root.current.temperature_2m) + (root.fahrenheit ? "F" : "C")
                : "—"
              font.pixelSize: Style.space(38)
              font.bold: true
            }
          }
          WeatherText {
            width: parent.width
            wrapMode: root.report.available ? Text.NoWrap : Text.Wrap
            elide: root.report.available ? Text.ElideRight : Text.ElideNone
            font.pixelSize: Style.font.bodySmall
            text: root.report.available
              ? root.nowCondition() + " · Feels like " + root.temp(root.current.apparent_temperature)
              : (root.report.error || root.nowCondition())
            color: view.muted
          }
          // When the rain starts or stops, if it will within a few hours.
          WeatherText {
            visible: root.nowcast !== "" && !root.report.stale
            width: parent.width
            text: root.icon(root.report.nowcast && root.report.nowcast.kind === "snow" ? 71 : 61, 1) + "  " + root.nowcast
            color: Commons.Color.accent
            font.pixelSize: Style.font.caption
          }
        }

        Column {
          id: heroRight
          width: parent.width * .41 - Style.space(14)
          anchors.right: parent.right
          anchors.rightMargin: Style.space(14)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(3)

          WeatherText {
            anchors.right: parent.right
            text: "TODAY’S HIGH / LOW"
            color: view.muted
            font.pixelSize: Style.font.caption
            font.letterSpacing: 1
          }
          WeatherText {
            width: parent.width
            anchors.right: parent.right
            horizontalAlignment: Text.AlignRight
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 12
            text: "↑ " + root.temp(root.report.today ? root.report.today.temperature_2m_max : null)
              + "  ↓ " + root.temp(root.report.today ? root.report.today.temperature_2m_min : null)
            font.pixelSize: Style.space(18)
            font.bold: true
          }
          WeatherText {
            width: parent.width
            horizontalAlignment: Text.AlignRight
            visible: root.report.today ? root.number(root.report.today.apparent_temperature_max) : false
            text: root.report.today
              ? "Feels like " + root.temp(root.report.today.apparent_temperature_max) + " / " + root.temp(root.report.today.apparent_temperature_min)
              : ""
            color: view.muted
            font.pixelSize: Style.font.caption
          }
          WeatherText {
            width: parent.width
            horizontalAlignment: Text.AlignRight
            visible: text !== ""
            text: Model.yesterdayNote(root.report.today, root.report.yesterday, root.fahrenheit)
            color: view.muted
            font.pixelSize: Style.font.caption
          }
        }
      }

      // Hourly: how the next twelve hours play out, or the selected day in
      // two-hour steps. Hidden until the helper has hourly data (a forecast
      // cached by an older version has none).
      Column {
        visible: root.shownHours.length > 0
        width: parent.width
        spacing: Style.space(4)

        WeatherText {
          text: root.laterDay
            ? root.dayName(root.day).toUpperCase() + " / EVERY 2 HOURS"
            : "NEXT " + root.shownHours.length + " HOURS"
          color: view.muted
          font.pixelSize: Style.font.caption
          font.letterSpacing: 1.5
        }

        Rectangle {
          width: parent.width
          height: Math.max(Style.space(66), Style.font.caption * 3 + Style.space(34))
          radius: Style.space(7)
          color: Util.alpha(view.ink, .035)

          Row {
            id: hourly
            anchors.fill: parent
            anchors.margins: Style.space(4)

            Repeater {
              model: root.shownHours

              Item {
                id: hour
                required property var modelData
                required property int index
                readonly property bool now: hour.index === 0 && !root.laterDay

                width: hourly.width / Math.max(1, root.shownHours.length)
                height: hourly.height

                // How much falls, as a gauge filling the cell from below:
                // full at a downpour (4 mm an hour).
                Rectangle {
                  anchors.bottom: parent.bottom
                  anchors.horizontalCenter: parent.horizontalCenter
                  width: parent.width - Style.space(4)
                  radius: Style.space(3)
                  readonly property real rate: root.number(hour.modelData.precipitation) ? hour.modelData.precipitation / (root.laterDay ? 2 : 1) : 0
                  height: rate >= .1 ? Math.max(Style.space(3), parent.height * Math.min(1, rate / 4)) : 0
                  color: Util.alpha(Commons.Color.accent, .16)
                }

                Column {
                  width: parent.width
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: Style.space(2)

                  WeatherText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: hour.now ? "Now" : root.hourLabel(hour.modelData.time)
                    font.pixelSize: Style.font.caption
                    color: hour.now ? Commons.Color.accent : view.muted
                  }
                  WeatherText {
                    width: parent.width
                    height: Style.space(16)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: root.icon(hour.modelData.weather_code, hour.modelData.is_day)
                    font.pixelSize: Style.space(14)
                    color: Commons.Color.accent
                  }
                  WeatherText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.temp(hour.modelData.temperature_2m)
                    font.bold: true
                    font.pixelSize: Style.font.caption
                  }
                  WeatherText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.number(hour.modelData.precipitation_probability) ? hour.modelData.precipitation_probability + "%" : "—"
                    color: view.muted
                    font.pixelSize: Style.font.caption
                  }
                }
              }
            }
          }
        }
      }

      // Metrics: wind, humidity, and air are current; rain and UV follow the
      // selected day. Air quality takes a fifth tile only when there is a reading.
      Row {
        id: metrics
        width: parent.width
        spacing: Style.space(6)
        readonly property int count: root.air ? 5 : 4
        readonly property real cell: (width - (count - 1) * spacing) / count

        Metric {
          width: metrics.cell
          label: "WIND"
          value: root.speed(root.current.wind_speed_10m)
          detail: root.windDetail()
        }
        Metric {
          width: metrics.cell
          label: "HUMIDITY"
          value: root.number(root.current.relative_humidity_2m) ? root.current.relative_humidity_2m + "%" : "—"
          detail: root.number(root.current.dew_point_2m) ? "Dew point " + root.temp(root.current.dew_point_2m) : "Relative humidity"
        }
        Metric {
          width: metrics.cell
          label: root.precipWord(root.day.weather_code).toUpperCase() + " CHANCE"
          value: root.number(root.day.precipitation_probability_max) ? root.day.precipitation_probability_max + "%" : "—"
          detail: root.days.length
            ? (root.amount(root.day) ? root.amount(root.day) + " · " : "") + root.dayName(root.day)
            : "Daily forecast"
        }
        Metric {
          width: metrics.cell
          label: "UV INDEX"
          value: root.number(root.day.uv_index_max) ? String(Math.round(root.day.uv_index_max)) : "—"
          detail: root.number(root.day.uv_index_max)
            ? root.uvLevel(root.day.uv_index_max) + " · " + root.dayName(root.day)
            : "Daily peak"
        }
        Metric {
          visible: root.air !== null
          width: metrics.cell
          label: "AIR QUALITY"
          value: root.air ? root.air.value : "—"
          tone: root.air && root.air.poor ? Commons.Color.urgent : view.ink
          detail: root.air ? root.air.detail : ""
        }
      }

      Column {
        visible: root.days.length > 0
        width: parent.width
        spacing: Style.space(4)

        WeatherText {
          text: "SIX-DAY OUTLOOK"
          color: view.muted
          font.pixelSize: Style.font.caption
          font.letterSpacing: 1.5
        }

        Row {
          width: parent.width
          spacing: Style.space(6)

          Repeater {
            model: root.days

            Rectangle {
              id: card
              required property var modelData
              required property int index
              readonly property bool current: root.selected === index

              width: (content.width - 5 * Style.space(6)) / 6
              height: Math.max(Style.space(76), cardColumn.implicitHeight + Style.space(12))
              radius: Style.space(7)
              color: current ? Util.alpha(Commons.Color.accent, .12) : Util.alpha(view.ink, forecastMouse.containsMouse ? .08 : .035)
              border.width: current ? 1 : 0
              border.color: Util.alpha(Commons.Color.accent, .55)
              Behavior on color { ColorAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }

              Column {
                id: cardColumn
                anchors.centerIn: parent
                width: parent.width - Style.space(8)
                spacing: Style.space(4)

                WeatherText {
                  width: parent.width
                  horizontalAlignment: Text.AlignHCenter
                  text: root.dayName(card.modelData)
                  font.pixelSize: Style.font.caption
                  color: card.current ? Commons.Color.accent : view.muted
                }
                WeatherText {
                  width: parent.width
                  horizontalAlignment: Text.AlignHCenter
                  // Glyphs differ in height; a fixed box keeps the rows below aligned.
                  height: Style.space(22)
                  verticalAlignment: Text.AlignVCenter
                  text: root.icon(card.modelData.weather_code, 1)
                  font.pixelSize: Style.space(18)
                  color: Commons.Color.accent
                }
                WeatherText {
                  width: parent.width
                  horizontalAlignment: Text.AlignHCenter
                  text: root.temp(card.modelData.temperature_2m_max) + " / " + root.temp(card.modelData.temperature_2m_min)
                  font.bold: true
                  font.pixelSize: Style.font.caption
                  fontSizeMode: Text.HorizontalFit
                  minimumPixelSize: Math.max(8, Style.font.caption - 2)
                }
                WeatherText {
                  width: parent.width
                  horizontalAlignment: Text.AlignHCenter
                  text: !root.number(card.modelData.precipitation_probability_max)
                    ? "—"
                    : card.modelData.precipitation_probability_max + "%"
                      + (root.amount(card.modelData) ? " · " + root.amount(card.modelData) : " " + root.precipWord(card.modelData.weather_code))
                  color: view.muted
                  font.pixelSize: Style.font.caption
                  fontSizeMode: Text.HorizontalFit
                  minimumPixelSize: Math.max(8, Style.font.caption - 2)
                }
              }
              MouseArea {
                id: forecastMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.selected = card.index
              }
            }
          }
        }
      }

      Row {
        id: skyRow
        width: parent.width
        spacing: Style.space(6)
        readonly property real cardHeight: Math.max(Style.space(84), Math.max(sunColumn.implicitHeight, moonColumn.implicitHeight) + Style.space(16))

        // Sun: the selected day's arc, with the sun riding it through today.
        Rectangle {
          width: (parent.width - parent.spacing) / 2
          height: skyRow.cardHeight
          radius: Style.space(8)
          color: Util.alpha(view.ink, .04)

          Column {
            id: sunColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Style.space(10)
            anchors.rightMargin: Style.space(10)
            spacing: Style.space(4)

            Item {
              width: parent.width
              height: Math.max(sunTitle.implicitHeight, daylightLabel.implicitHeight)

              WeatherText {
                id: sunTitle
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "SUN / " + (root.days.length ? root.dayName(root.day).toUpperCase() : "TODAY")
                color: view.muted
                font.pixelSize: Style.font.caption
                font.letterSpacing: 1.2
              }
              WeatherText {
                id: daylightLabel
                anchors.left: sunTitle.right
                anchors.leftMargin: Style.space(6)
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                text: root.number(root.day.daylight_duration)
                  ? Math.floor(Math.round(root.day.daylight_duration / 60) / 60) + "h " + (Math.round(root.day.daylight_duration / 60) % 60) + "m daylight"
                  : "Unavailable"
                color: view.muted
                font.pixelSize: Style.font.caption
              }
            }

            Item {
              id: sky
              width: parent.width
              height: Style.space(34)
              // Other days have no "now", so the sun rests at the top of the arc.
              readonly property bool tracked: !isNaN(root.sunProgress)
              readonly property real t: tracked ? Math.max(0, Math.min(1, root.sunProgress)) : .5
              readonly property bool night: tracked && (root.sunProgress < 0 || root.sunProgress > 1)
              readonly property real padX: Style.space(8)
              readonly property real horizonY: height - Style.space(4)
              readonly property real peakY: Math.max(Style.space(9), height * .28)
              readonly property real ctrlY: Model.sunArcControlY(horizonY, peakY)
              readonly property real ctrlX1: padX + (width - padX * 2) * .25
              readonly property real ctrlX2: padX + (width - padX * 2) * .75

              Canvas {
                id: sunCanvas
                anchors.fill: parent
                onPaint: {
                  var ctx = getContext("2d")
                  ctx.reset()
                  ctx.strokeStyle = Util.alpha(Commons.Color.accent, .45)
                  ctx.lineWidth = 1.5
                  ctx.beginPath()
                  ctx.moveTo(sky.padX, sky.horizonY)
                  ctx.bezierCurveTo(sky.ctrlX1, sky.ctrlY, sky.ctrlX2, sky.ctrlY, width - sky.padX, sky.horizonY)
                  ctx.stroke()
                  ctx.strokeStyle = Util.alpha(view.ink, .12)
                  ctx.beginPath()
                  ctx.moveTo(0, sky.horizonY)
                  ctx.lineTo(width, sky.horizonY)
                  ctx.stroke()
                }
                Connections {
                  target: Commons.Color
                  function onAccentChanged() { sunCanvas.requestPaint() }
                  function onForegroundChanged() { sunCanvas.requestPaint() }
                }
                Connections {
                  target: Commons.Color.popups
                  function onTextChanged() { sunCanvas.requestPaint() }
                }
              }
              WeatherText {
                x: Math.max(0, Math.min(sky.width - width, Model.bezier(sky.padX, sky.ctrlX1, sky.ctrlX2, sky.width - sky.padX, sky.t) - width / 2))
                y: Math.max(0, Math.min(sky.height - height, Model.bezier(sky.horizonY, sky.ctrlY, sky.ctrlY, sky.horizonY, sky.t) - height / 2))
                text: root.icon(0, 1)
                color: Commons.Color.accent
                opacity: sky.night ? .35 : 1
                font.pixelSize: Style.space(16)
                Behavior on x { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
              }
            }

            Item {
              width: parent.width
              height: Math.max(sunriseLabel.implicitHeight, sunsetLabel.implicitHeight)

              WeatherText {
                id: sunriseLabel
                anchors.left: parent.left
                text: "↑ " + root.clock(root.day.sunrise)
                font.bold: true
                font.pixelSize: Style.font.caption
              }
              WeatherText {
                id: sunsetLabel
                anchors.right: parent.right
                text: "↓ " + root.clock(root.day.sunset)
                font.bold: true
                font.pixelSize: Style.font.caption
              }
            }
          }
        }

        // Moon: approximate phase, drawn the way it appears from this hemisphere.
        Rectangle {
          width: (parent.width - parent.spacing) / 2
          height: skyRow.cardHeight
          radius: Style.space(8)
          color: Util.alpha(view.ink, .04)

          Column {
            id: moonColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Style.space(10)
            anchors.rightMargin: Style.space(10)
            spacing: Style.space(4)

            Item {
              width: parent.width
              height: Math.max(moonTitle.implicitHeight, moonApprox.implicitHeight)

              WeatherText {
                id: moonTitle
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "MOON / TONIGHT"
                color: view.muted
                font.pixelSize: Style.font.caption
                font.letterSpacing: 1.2
              }
              WeatherText {
                id: moonApprox
                anchors.left: moonTitle.right
                anchors.leftMargin: Style.space(6)
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                text: "Approx. cycle"
                color: view.muted
                font.pixelSize: Style.font.caption
              }
            }

            Row {
              width: parent.width
              height: Style.space(34)
              spacing: Style.space(10)

              Canvas {
                id: moonCanvas
                width: Style.space(32)
                height: width
                anchors.verticalCenter: parent.verticalCenter
                onPaint: {
                  var ctx = getContext("2d")
                  var r = width * .45, cx = width / 2, cy = height / 2
                  var p = root.moon.phase || 0
                  ctx.reset()
                  ctx.fillStyle = Util.alpha(Commons.Color.accent, .13)
                  ctx.beginPath()
                  ctx.arc(cx, cy, r, 0, Math.PI * 2)
                  ctx.fill()

                  // Lit region: the limb on the lit side, closed by the
                  // terminator (the limb squashed by cos of the phase angle).
                  // Waxing is lit on the right in the north, left in the south.
                  var side = Model.moonLitSide(p, root.moon.southern === true)
                  var k = Math.cos(2 * Math.PI * p)
                  var steps = 60, j, x, y
                  ctx.fillStyle = Commons.Color.accent
                  ctx.beginPath()
                  for (j = 0; j <= steps; j++) {
                    y = -r + 2 * r * j / steps
                    x = Math.sqrt(Math.max(0, r * r - y * y))
                    if (j === 0) ctx.moveTo(cx + side * x, cy + y)
                    else ctx.lineTo(cx + side * x, cy + y)
                  }
                  for (j = steps; j >= 0; j--) {
                    y = -r + 2 * r * j / steps
                    x = Math.sqrt(Math.max(0, r * r - y * y))
                    ctx.lineTo(cx + side * k * x, cy + y)
                  }
                  ctx.closePath()
                  ctx.fill()
                }
                Connections { target: root; function onMoonChanged() { moonCanvas.requestPaint() } }
                Connections { target: Commons.Color; function onAccentChanged() { moonCanvas.requestPaint() } }
              }
              Column {
                width: parent.width - moonCanvas.width - parent.spacing
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(2)

                WeatherText {
                  width: parent.width
                  text: root.moon.name
                  font.pixelSize: Style.font.bodySmall
                  font.bold: true
                }
                WeatherText {
                  width: parent.width
                  text: root.moon.illumination + "% illuminated"
                  color: view.muted
                  font.pixelSize: Style.font.caption
                }
              }
            }

            WeatherText {
              width: parent.width
              text: root.moonOutlook()
              font.pixelSize: Style.font.caption
              fontSizeMode: Text.HorizontalFit
              minimumPixelSize: Math.max(8, Style.font.caption - 2)
            }
          }
        }
      }

      WeatherText {
        visible: root.report.available
        width: parent.width
        wrapMode: Text.Wrap
        elide: Text.ElideNone
        font.pixelSize: Style.font.caption
        color: root.report.stale ? Commons.Color.urgent : view.muted
        text: (root.report.stale ? "SAVED FORECAST · " : "UPDATED · ")
          + (root.report.ageMinutes === 0 ? "just now" : root.report.ageMinutes + " min ago")
          + "  /  Open-Meteo"
          + (root.alerts.length ? "  /  NWS alerts" : "")
          + (root.observed ? "  /  " + root.observedNote() : "")
          + (root.report.error ? "  /  " + root.report.error : "")
      }
    }
  }
}
