import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui

// One system readout, picked by the layout entry's "stat" setting (icons as in the Arch Waybar):
//   net (download and upload speed), cpu, mem, disk (root filesystem), temp (hottest sensor)
// Hidden when it has nothing to show (no sensors, for temp). Click opens btop.
BarWidget {
  id: root
  moduleName: "orbit.stats"

  readonly property string stat: (root.settings && root.settings.stat) || "cpu"
  property var previous: null
  property string label: ""
  property string tip: ""

  visible: label !== ""
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // Raw counters, one per line: cpu total and idle jiffies, memory total and
  // available (kB), received and sent bytes (all interfaces but lo), root disk
  // use (%), hottest temperature (millidegrees; empty without sensors).
  readonly property string probeScript: "awk '/^cpu /{t=0; for (i=2; i<=NF; i++) t+=$i; print t, $5+$6}' /proc/stat;"
    + "awk '/^MemTotal/{t=$2} /^MemAvailable/{a=$2} END{print t, a}' /proc/meminfo;"
    + "awk 'NR>2{sub(/^ +/, \"\"); split($0, f, /[: ]+/); if (f[1] != \"lo\") {r+=f[2]; s+=f[10]}} END{print r+0, s+0}' /proc/net/dev;"
    + "df -P / | awk 'NR==2{sub(/%/, \"\", $5); print $5}';"
    + "cat /sys/class/thermal/thermal_zone*/temp /sys/class/hwmon/hwmon*/temp*_input 2>/dev/null | sort -n | tail -n 1"

  function speed(bytesPerSecond) {
    var units = ["B", "K", "M", "G"]
    var v = Math.max(0, bytesPerSecond), i = 0
    while (v >= 1000 && i < units.length - 1) { v /= 1024; i++ }
    return (v < 10 && i > 0 ? v.toFixed(1) : Math.round(v)) + units[i]
  }

  function update(out) {
    var lines = String(out).trim().split("\n")
    var n = function(line, i) { return Number(((lines[line] || "").trim().split(/\s+/))[i]) || 0 }
    var now = { time: Date.now(), cpuTotal: n(0, 0), cpuIdle: n(0, 1), rx: n(2, 0), tx: n(2, 1) }
    var prev = root.previous
    root.previous = now

    if (root.stat === "net") {
      if (!prev) return
      var secs = Math.max(0.5, (now.time - prev.time) / 1000)
      var down = (now.rx - prev.rx) / secs, up = (now.tx - prev.tx) / secs
      root.label = "󰇚 " + speed(down) + "  󰕒 " + speed(up)
      root.tip = "Download " + speed(down) + "/s\nUpload " + speed(up) + "/s"
    } else if (root.stat === "cpu") {
      if (!prev) return
      var total = now.cpuTotal - prev.cpuTotal
      var busy = total > 0 ? Math.round(100 * (1 - (now.cpuIdle - prev.cpuIdle) / total)) : 0
      root.label = "󰍛 " + busy + "%"
      root.tip = "CPU " + busy + "%"
    } else if (root.stat === "mem") {
      var memTotal = n(1, 0), memFree = n(1, 1)
      var used = memTotal > 0 ? Math.round(100 * (1 - memFree / memTotal)) : 0
      root.label = " " + used + "%"
      root.tip = "Memory " + (((memTotal - memFree) / 1048576).toFixed(1)) + " of " + ((memTotal / 1048576).toFixed(1)) + " GiB"
    } else if (root.stat === "disk") {
      root.label = "󰋊 " + n(3, 0) + "%"
      root.tip = "Disk (/) " + n(3, 0) + "% used"
    } else if (root.stat === "temp") {
      var milli = n(4, 0)
      root.label = milli > 0 ? "󰈸 " + Math.round(milli / 1000) + "°" : ""
      root.tip = "Hottest sensor " + Math.round(milli / 1000) + "°C"
    }
  }

  Process {
    id: probe
    command: ["sh", "-c", root.probeScript]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.update(text)
    }
  }

  Timer {
    interval: 2000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!probe.running) probe.running = true
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.label
    horizontalMargin: 6
    tooltipText: root.tip
    onPressed: function(b) { if (root.bar) root.bar.run("omarchy-launch-or-focus-tui btop") }
  }
}
