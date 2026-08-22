import QtQuick
import QtQuick.Controls
import Quickshell.Io
import qs.Commons
import qs.Ui

Panel {
  id: root
  moduleName: "io.github.yashasewi.trackpad-input-controls"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  property var status: ({})
  property string errorMessage: ""
  property bool refreshing: false
  property bool actionRunning: false
  property string actionName: ""
  property string statusOutput: ""
  property string statusError: ""
  property int statusExitCode: -1
  property bool statusExited: false
  property bool statusOutputDone: false
  property bool statusErrorDone: false
  property string actionOutput: ""
  property string actionError: ""
  property int actionExitCode: -1
  property bool actionExited: false
  property bool actionOutputDone: false
  property bool actionErrorDone: false

  readonly property string helperPath: String(Qt.resolvedUrl("input-control")).replace(/^file:\/\//, "")
  readonly property int outputLimit: 65536
  readonly property bool configured: status && status.configured === true
  readonly property var settings: status && status.settings ? status.settings : ({})
  readonly property bool busy: refreshing || actionRunning
  readonly property color foreground: bar ? bar.foreground : Color.foreground
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

  function open() {
    root.controller.show()
    refreshStatus()
  }

  function close() {
    root.controller.hide()
  }

  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root.hostWidget || root, direction)
    return false
  }

  function parseStatus(text) {
    try {
      var parsed = JSON.parse(String(text || "").trim())
      if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) throw new Error("not an object")
      status = parsed
      if (parsed.warning) errorMessage = String(parsed.warning)
      else errorMessage = ""
      return true
    } catch (error) {
      errorMessage = "The input helper returned invalid status data."
      return false
    }
  }

  function boundedHelperCommand(args) {
    var script = 'limit="$1"; shift; "$@" > >(head -c "$limit") 2> >(head -c "$limit" >&2)'
    return ["bash", "-c", script, "trackpad-input-control", String(outputLimit), helperPath].concat(args)
  }

  function resetStatusRun() {
    statusOutput = ""
    statusError = ""
    statusExitCode = -1
    statusExited = false
    statusOutputDone = false
    statusErrorDone = false
  }

  function refreshStatus() {
    if (busy || helperPath === "") return
    errorMessage = ""
    refreshing = true
    resetStatusRun()
    statusProcess.command = boundedHelperCommand(["status"])
    statusProcess.running = true
  }

  function finishStatus() {
    if (!statusExited || !statusOutputDone || !statusErrorDone) return
    refreshing = false
    if (statusExitCode !== 0) errorMessage = statusError.trim() || statusOutput.trim() || "Unable to read input settings."
    else parseStatus(statusOutput)
  }

  function resetActionRun() {
    actionOutput = ""
    actionError = ""
    actionExitCode = -1
    actionExited = false
    actionOutputDone = false
    actionErrorDone = false
  }

  function runAction(name, args) {
    if (busy || helperPath === "") return
    errorMessage = ""
    actionRunning = true
    actionName = name
    resetActionRun()
    actionProcess.command = boundedHelperCommand(args)
    actionProcess.running = true
  }

  function finishAction() {
    if (!actionExited || !actionOutputDone || !actionErrorDone) return
    actionRunning = false
    if (actionExitCode !== 0) {
      errorMessage = actionError.trim() || actionOutput.trim() || actionName + " failed."
      return
    }
    parseStatus(actionOutput)
  }

  function updateSetting(name, value) {
    if (busy) return
    var nextSettings = Object.assign({}, root.settings)
    if (value === "true" || value === "false") nextSettings[name] = value === "true"
    else if (name === "accel_profile") nextSettings[name] = value
    else nextSettings[name] = Number(value)
    status = Object.assign({}, status, { settings: nextSettings })
    runAction("Update", ["set", name, String(value)])
  }

  Component.onCompleted: refreshStatus()

  Process {
    id: statusProcess
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.statusOutput = String(text || "")
        root.statusOutputDone = true
        root.finishStatus()
      }
    }
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.statusError = String(text || "")
        root.statusErrorDone = true
        root.finishStatus()
      }
    }
    onExited: function(exitCode) {
      root.statusExitCode = exitCode
      root.statusExited = true
      root.finishStatus()
    }
  }

  Process {
    id: actionProcess
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.actionOutput = String(text || "")
        root.actionOutputDone = true
        root.finishAction()
      }
    }
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.actionError = String(text || "")
        root.actionErrorDone = true
        root.finishAction()
      }
    }
    onExited: function(exitCode) {
      root.actionExitCode = exitCode
      root.actionExited = true
      root.finishAction()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.hostWidget || root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(360))
    contentHeight: panel.fittedContentHeight(content.implicitHeight, Style.space(560))

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      ScrollView {
        anchors.fill: parent
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

        Column {
          id: content
          width: parent.width
          spacing: Style.space(14)

          Item {
            width: parent.width
            implicitHeight: Math.max(icon.implicitHeight, labels.implicitHeight)

            Text {
              id: icon
              text: "󰍽"
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.display
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
            }

            Column {
              id: labels
              anchors.left: icon.right
              anchors.leftMargin: Style.space(14)
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(2)

              Text {
                text: "Trackpad Settings"
                color: root.foreground
                font.family: root.fontFamily
                font.pixelSize: Style.font.title
                font.bold: true
              }
              Text {
                text: root.configured ? "HYPRLAND SETTINGS" : "SETUP REQUIRED"
                color: Qt.darker(root.foreground, 1.4)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: true
                font.letterSpacing: 1.2
              }
            }
          }

          Text {
            visible: root.errorMessage !== ""
            width: parent.width
            text: root.errorMessage
            textFormat: Text.PlainText
            color: Color.urgent
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
          }

          Column {
            visible: !root.refreshing && !root.configured
            width: parent.width
            spacing: Style.space(10)

            PanelSeparator { foreground: root.foreground }
            Text {
              width: parent.width
              text: "Enable this plugin to create its own settings file and add one removable include to your Hyprland configuration. It does not modify your existing input overrides."
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.body
              wrapMode: Text.WordWrap
            }
            Button {
              text: "Enable Input Controls"
              enabled: !root.busy
              onClicked: root.runAction("Setup", ["setup"])
            }
          }

          Column {
            visible: root.configured
            width: parent.width
            spacing: Style.space(14)

            PanelSeparator { foreground: root.foreground }

            Column {
              width: parent.width
              spacing: Style.space(6)
              PanelSectionHeader { text: "POINTER SPEED"; foreground: root.foreground; fontFamily: root.fontFamily }
              PanelSlider {
                width: parent.width
                bar: root.bar
                minimum: -1
                maximum: 1
                step: 0.05
                value: Number(root.settings.sensitivity || 0)
                onReleased: function(value) { root.updateSetting("sensitivity", Number(value).toFixed(2)) }
              }
              Text {
                text: Number(root.settings.sensitivity || 0).toFixed(2)
                color: Qt.darker(root.foreground, 1.4)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                anchors.right: parent.right
              }

              Text {
                text: "Acceleration profile"
                color: root.foreground
                font.family: root.fontFamily
                font.pixelSize: Style.font.body
              }
              ButtonGroup {
                options: ["adaptive", "flat"]
                value: String(root.settings.accel_profile || "adaptive")
                onChanged: function(value) { root.updateSetting("accel_profile", value) }
              }
            }

            PanelSeparator { foreground: root.foreground }

            Column {
              width: parent.width
              spacing: Style.space(8)
              PanelSectionHeader { text: "TRACKPAD"; foreground: root.foreground; fontFamily: root.fontFamily }
              PanelSlider {
                width: parent.width
                bar: root.bar
                minimum: 0.1
                maximum: 2
                step: 0.05
                value: Number(root.settings.scroll_factor || 0.4)
                onReleased: function(value) { root.updateSetting("scroll_factor", Number(value).toFixed(2)) }
              }
              Text {
                text: "Scroll speed " + Number(root.settings.scroll_factor || 0.4).toFixed(2)
                color: Qt.darker(root.foreground, 1.4)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }

              Row {
                width: parent.width
                spacing: Style.space(12)
                Text {
                  text: "Natural scrolling"
                  color: root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.body
                  anchors.verticalCenter: parent.verticalCenter
                  width: parent.width - natural.width - parent.spacing
                }
                ToggleSwitch {
                  id: natural
                  checked: root.settings.natural_scroll === true
                  busy: root.busy
                  foreground: root.foreground
                  onToggled: root.updateSetting("natural_scroll", checked ? "false" : "true")
                }
              }

              Row {
                width: parent.width
                spacing: Style.space(12)
                Text {
                  text: "Disable while typing"
                  color: root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.body
                  anchors.verticalCenter: parent.verticalCenter
                  width: parent.width - typing.width - parent.spacing
                }
                ToggleSwitch {
                  id: typing
                  checked: root.settings.disable_while_typing === true
                  busy: root.busy
                  foreground: root.foreground
                  onToggled: root.updateSetting("disable_while_typing", checked ? "false" : "true")
                }
              }

              Row {
                width: parent.width
                spacing: Style.space(12)
                Text {
                  text: "Tap to click"
                  color: root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.body
                  anchors.verticalCenter: parent.verticalCenter
                  width: parent.width - tapClick.width - parent.spacing
                }
                ToggleSwitch {
                  id: tapClick
                  checked: root.settings.tap_to_click === true
                  busy: root.busy
                  foreground: root.foreground
                  onToggled: root.updateSetting("tap_to_click", checked ? "false" : "true")
                }
              }

              Row {
                width: parent.width
                spacing: Style.space(12)
                Text {
                  text: "Tap and drag"
                  color: root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.body
                  anchors.verticalCenter: parent.verticalCenter
                  width: parent.width - tapDrag.width - parent.spacing
                }
                ToggleSwitch {
                  id: tapDrag
                  checked: root.settings.tap_and_drag === true
                  busy: root.busy
                  foreground: root.foreground
                  onToggled: root.updateSetting("tap_and_drag", checked ? "false" : "true")
                }
              }
            }

            PanelSeparator { foreground: root.foreground }

            Button {
              text: "Reset to Defaults"
              bordered: true
              foreground: root.foreground
              fontFamily: root.fontFamily
              enabled: !root.busy
              onClicked: root.runAction("Reset", ["reset"])
            }
          }
        }
      }
    }
  }
}
