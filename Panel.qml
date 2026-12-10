import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

Panel {
  id: root
  moduleName: "neil.weather"
  ipcTarget: "neil.weather"

  property var anchorItem: null
  property var hostWidget: null
  property var report: ({available: false, error: "Loading weather…"})
  property int selected: 0
  // Which active alert the banner shows, and whether its text is open.
  property int alertIndex: 0
  property bool alertOpen: false
  // Set once the helper prints a report; a run that ends without one failed.
  property bool reported: false
  // Queues an explicit refresh (or location change) that lands while a check is already running.
  property bool pendingForce: false

  readonly property bool loading: fetch.running
  readonly property var days: report.days || []
  readonly property var day: days.length ? days[Math.min(selected, days.length - 1)] : ({})
  readonly property var current: report.current || ({})
  // Precipitation a nearby NWS station is reporting right now (US only).
  readonly property var observed: report.observed || null
  readonly property var moon: report.moon || ({name: "—", illumination: 0, phase: 0})
  // NWS watches, warnings, and advisories for the location (US only), most
  // dangerous first.
  readonly property var alerts: report.alerts || []
  readonly property var alert: alerts.length ? alerts[Math.min(alertIndex, alerts.length - 1)] : null
  readonly property var leadAlert: alerts.length ? alerts[0] : null
  readonly property bool warning: Model.alertUrgent(leadAlert)
  readonly property string nowcast: Model.nowcastText(report.nowcast, twelveHour)
  readonly property var air: Model.air(report.air, report.timezone)

  // Units and clock follow the system locale unless a setting says otherwise;
  // the rules live in Model.js.
  readonly property bool fahrenheit: Model.usesFahrenheit(setting("unit", "auto"), Qt.locale().measurementSystem)
  readonly property string windUnit: Model.windUnit(setting("wind", "auto"), setting("unit", "auto"), Qt.locale().measurementSystem)
  readonly property bool twelveHour: Model.usesTwelveHourClock(Qt.locale().timeFormat(Locale.ShortFormat))

  readonly property bool stale: report.available === true && report.stale === true
  // Watches and warnings put their glyph in front; advisories stay in the panel.
  readonly property string label: (leadAlert && (warning || leadAlert.tier === "watch") ? Model.alertIcon(leadAlert.event) + "  " : "")
    + (report.available
      ? icon(current.weather_code, current.is_day) + " " + temp(current.temperature_2m)
      : icon(undefined) + " —")
  // Stacked lines for left/right vertical bars so the pill never overflows sideways.
  readonly property string verticalLabel: (leadAlert && (warning || leadAlert.tier === "watch") ? Model.alertIcon(leadAlert.event) + "\n" : "")
    + (report.available
      ? icon(current.weather_code, current.is_day) + "\n" + temp(current.temperature_2m)
      : icon(undefined) + "\n—")
  readonly property string tooltip: report.available
    ? (leadAlert ? leadAlert.event + " " + alertUntil(leadAlert) + (alerts.length > 1 ? " (+" + (alerts.length - 1) + ")" : "") + "\n" : "")
      + report.location
      + (observed ? " · " + Model.observedBrief(observed) : "")
      + (nowcast ? " · " + nowcast : "")
      + " · Today ↑ " + temp(report.today ? report.today.temperature_2m_max : null)
      + " ↓ " + temp(report.today ? report.today.temperature_2m_min : null)
      + (report.stale ? " · saved forecast" : "")
    : report.error

  readonly property var hours: report.hours || []
  // A later day shows its own hours, two to a cell; today shows the next twelve.
  readonly property bool laterDay: days.length > 0 && day.date !== report.localDate
  readonly property var shownHours: laterDay ? ((report.dayHours || {})[day.date] || []) : hours
  readonly property real sunProgress: Model.sunProgress(day, report.localDate, report.localTime)

  // Thin wrappers that bind the current unit and clock settings.
  function number(v) { return Model.number(v) }
  function temp(v) { return Model.temp(v, fahrenheit) }
  function speed(v) { return Model.speed(v, windUnit) }
  function windDetail() { return Model.windDetail(current, windUnit) }
  function uvLevel(v) { return Model.uvLevel(v) }
  function clock(v) { return Model.clock(v, twelveHour) }
  function hourLabel(v) { return Model.hourLabel(v, twelveHour) }
  function precipWord(code) { return Model.precipWord(code) }
  function amount(d) { return Model.amount(d, fahrenheit) }
  function alertUntil(a) { return Model.alertUntil(a, report.localDate, twelveHour) }
  function icon(code, isDay) { return Model.icon(code, isDay) }
  function condition(code) { return Model.condition(code) }
  function nowCondition() { return Model.nowCondition(current.weather_code, observed) }
  function observedNote() { return Model.observedNote(observed) }
  function moonOutlook() { return Model.moonOutlook(moon) }

  readonly property var labelLocale: Qt.locale(Commons.I18n.formatLocale)

  function dayName(d) {
    if (!d || !d.date) return ""
    return d.date === report.localDate ? "Today" : new Date(d.date + "T12:00:00").toLocaleDateString(labelLocale, "ddd")
  }

  function refresh(force) {
    if (fetch.running) {
      if (force === true) pendingForce = true
      return
    }
    pendingForce = false
    var script = decodeURIComponent(Qt.resolvedUrl("weather.py").toString().replace(/^file:\/\//, ""))
    var notify = String(setting("notify", "off")).trim().toLowerCase()
    fetch.command = ["python3", script, "--notify", notify === "alerts" || notify === "all" ? notify : "off"].concat(force === true ? ["--force"] : [])
    reported = false
    fetch.running = true
  }

  function suppressHover(value) {
    if (root.bar && root.bar.setCenterHoverRevealSuppressed) root.bar.setCenterHoverRevealSuppressed(value)
  }

  function open() {
    openFromHotkey()
  }

  function openFromHotkey() {
    // Always open on today, whichever day was being inspected last time.
    root.selected = 0
    root.alertIndex = 0
    root.alertOpen = false
    weatherView.resetScroll()
    root.controller.show()
    refresh()
    Qt.callLater(function() { if (root.opened) root.suppressHover(true) })
  }

  function toggle() {
    if (opened) close()
    else openFromHotkey()
  }

  function close() {
    suppressHover(false)
    root.controller.hide()
  }

  Process {
    id: fetch
    stdout: SplitParser {
      onRead: data => {
        root.reported = true
        try {
          root.report = JSON.parse(data)
          root.selected = Math.min(root.selected, Math.max(0, root.days.length - 1))
          root.alertIndex = Math.min(root.alertIndex, Math.max(0, root.alerts.length - 1))
          if (!root.alerts.length) root.alertOpen = false
        } catch (e) {
          root.report = Object.assign({}, root.report, {stale: true, error: "Could not read weather response"})
        }
      }
    }
    // weather.py prints a report on every path, so silence means it never
    // ran (no python3) or crashed. Say so instead of loading forever.
    onRunningChanged: {
      if (running) return
      if (!root.reported) {
        root.report = Object.assign({}, root.report, {stale: true, error: "Weather helper failed · check that python3 is installed"})
      }
      if (root.pendingForce) {
        root.pendingForce = false
        Qt.callLater(function() { root.refresh(true) })
      }
    }
  }

  Timer {
    interval: 60000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  FileView {
    path: Quickshell.env("HOME") + "/.local/state/omarchy/settings/weather.json"
    watchChanges: true
    printErrors: false
    onFileChanged: {
      reload()
      root.refresh(true)
    }
  }

  KeyboardPanel {
    id: popup
    anchorItem: root.anchorItem
    owner: root.hostWidget || root
    bar: root.bar
    open: root.opened
    // Anchor under the widget rather than the middle of the bar, so the
    // popup follows wherever the widget is placed.
    centerOnBar: false
    padding: Style.space(12)
    focusTarget: catcher
    contentWidth: fittedContentWidth(Style.space(512))
    contentHeight: fittedContentHeight(weatherView.implicitHeight)

    PanelKeyCatcher {
      id: catcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) {
        if (root.bar) root.bar.switchPanelFrom(root.hostWidget || root, direction)
      }
      onMoveRequested: function(dx, dy) {
        if (dx && root.days.length) root.selected = Math.max(0, Math.min(root.days.length - 1, root.selected + dx))
        if (dy) weatherView.scrollBy(dy * Style.space(56))
      }
      onTextKey: function(text, modifiers) {
        if (modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return
        if (text === "r" || text === "R") root.refresh(true)
        else if ((text === "a" || text === "A") && root.alerts.length) root.alertOpen = !root.alertOpen
        else if ((text === "[" || text === "]") && root.alerts.length > 1) {
          root.alertIndex = (root.alertIndex + (text === "]" ? 1 : root.alerts.length - 1)) % root.alerts.length
          root.alertOpen = true
        } else if (text >= "1" && text <= "6" && root.days.length) {
          root.selected = Math.min(root.days.length - 1, Number(text) - 1)
        }
      }

      WeatherView {
        id: weatherView
        anchors.fill: parent
        weather: root
      }
    }
  }
}
