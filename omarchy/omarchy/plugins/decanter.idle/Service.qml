import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "IdleModel.js" as IdleModel
import qs.Commons

// Turns the displays off and suspends when idle. Omarchy still does the lock.
//
// Set displayOff and suspend in omarchy/shell-idle.json, in seconds, 0 is off.
// Check on it with `omarchy-shell decanter.idle status`
Item {
  id: root

  property var shell: null

  readonly property string pluginDir: Quickshell.env("HOME") + "/.config/omarchy/plugins/decanter.idle"
  readonly property int graceSeconds: 60
  readonly property int stepSeconds: 30
  readonly property int downloadRetrySeconds: 300

  property int idleSeconds: 0
  property bool blanked: false
  property bool needsWake: false
  property var status: null
  property string lastEvent: "starting"

  function logEvent(event) {
    root.lastEvent = new Date().toISOString() + " " + event
    console.log("decanter idle " + root.lastEvent)
  }

  function handleStatus(line) {
    if (!idleMonitor.isIdle) return

    root.status = IdleModel.parseStatus(line)
    var next = IdleModel.advance(root.idleSeconds, root.stepSeconds, root.blanked, root.status)
    root.idleSeconds = next.idleSeconds
    if (next.blank) blankDisplays()
    if (next.suspend && !downloadCheck.running) downloadCheck.running = true
  }

  function blankDisplays() {
    logEvent("displays-off")
    root.blanked = true
    root.needsWake = true
    blankProcess.running = true
  }

  // The check takes a minute, so make sure nobody came back. Exit 10 is busy.
  function handleDownloadCheck(exitCode) {
    if (!idleMonitor.isIdle || !root.status || root.status.enabled !== true || !(root.status.suspend > 0)) return
    if (exitCode === 10) {
      logEvent("suspend-postponed")
      root.idleSeconds = Math.max(0, root.status.suspend - root.downloadRetrySeconds)
      return
    }

    logEvent("suspend")
    // start over, in case it wakes with nobody there
    root.idleSeconds = 0
    root.blanked = false
    root.needsWake = true
    suspendProcess.running = true
  }

  function handleIdleChanged() {
    if (idleMonitor.isIdle) {
      root.idleSeconds = root.graceSeconds
      return
    }

    root.idleSeconds = 0
    root.blanked = false
    if (root.needsWake) {
      logEvent("wake")
      root.needsWake = false
      wakeProcess.running = true
    }
  }

  IdleMonitor {
    id: idleMonitor
    timeout: root.graceSeconds
    respectInhibitors: true
    onIsIdleChanged: root.handleIdleChanged()
  }

  Timer {
    interval: root.stepSeconds * 1000
    repeat: true
    running: idleMonitor.isIdle
    onTriggered: if (!statusProcess.running) statusProcess.running = true
  }

  Process {
    id: statusProcess
    command: ["bash", "-lc", 'exec bash "$1"', "bash", root.pluginDir + "/idle-status.sh"]
    stdout: SplitParser {
      onRead: function(line) { root.handleStatus(line) }
    }
  }

  // skipped when locked, the lock screen does this itself
  Process {
    id: blankProcess
    command: ["bash", "-lc", '[[ $(omarchy-shell lock isLocked 2>/dev/null) == "true" ]] || { omarchy-brightness-keyboard off; omarchy-brightness-display off; }']
  }

  Process {
    id: wakeProcess
    command: ["bash", "-lc", "omarchy-system-wake"]
  }

  Process {
    id: downloadCheck
    command: ["bash", root.pluginDir + "/download-check.sh"]
    stdout: SplitParser {
      onRead: function(line) { root.logEvent("download-check " + line) }
    }
    onExited: function(exitCode) { root.handleDownloadCheck(exitCode) }
  }

  Process {
    id: suspendProcess
    command: ["systemctl", "suspend"]
  }

  Component.onCompleted: logEvent("ready")

  ShellIpc {
    target: "decanter.idle"

    function status(): string {
      return JSON.stringify({
        idle: idleMonitor.isIdle,
        idleSeconds: root.idleSeconds,
        blanked: root.blanked,
        checkingDownloads: downloadCheck.running,
        lastStatus: root.status,
        lastEvent: root.lastEvent
      })
    }
  }
}
