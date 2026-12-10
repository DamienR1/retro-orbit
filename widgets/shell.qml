// Retro Orbit desktop widgets: mission clock, surface conditions (weather), calendar.
// Run: qs -p ~/.config/retro-orbit/widgets   (retro-theme --widgets on starts it at login)
// Shown on the main monitor (Hyprland monitor 0) only while its workspace has no windows.
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

ShellRoot {
    id: shell
    property var mission: ({})
    property var weather: ({})
    property var cal: ({ configured: false, days: [], today: [] })

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // main monitor = Hyprland's monitor 0 (the laptop panel on a laptop)
    readonly property var mainMonitor: Hyprland.monitors.values.find(m => m.id === 0) ?? Hyprland.monitors.values[0] ?? null
    readonly property var mainWorkspace: mainMonitor ? mainMonitor.activeWorkspace : null
    readonly property bool workspaceEmpty: !mainWorkspace || mainWorkspace.toplevels.values.length === 0

    component Feed: Process {
        property string what
        property var sink
        command: ["python3", "-I", Quickshell.shellPath("data.py"), what]
        running: true
        stdout: StdioCollector {
            onStreamFinished: { try { sink(JSON.parse(text)) } catch (e) { console.warn("retro-widgets:", what, e) } }
        }
    }
    Feed { id: missionFeed; what: "mission"; sink: v => shell.mission = v }
    Feed { id: weatherFeed; what: "weather"; sink: v => shell.weather = v }
    Feed { id: calFeed; what: "calendar"; sink: v => shell.cal = v }

    Timer { interval: 15 * 60 * 1000; running: true; repeat: true; onTriggered: weatherFeed.running = true }
    Timer { interval: 10 * 60 * 1000; running: true; repeat: true; onTriggered: calFeed.running = true }
    // a new day: re-read today's agenda right after midnight
    property int day: clock.date.getDate()
    onDayChanged: calFeed.running = true

    PanelWindow {
        screen: Quickshell.screens.find(s => shell.mainMonitor && s.name === shell.mainMonitor.name) ?? Quickshell.screens[0]
        visible: shell.workspaceEmpty
        anchors { top: true; right: true }
        margins { top: 64; right: 24 }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "retro-widgets"
        color: "transparent"
        implicitWidth: row.implicitWidth
        implicitHeight: row.implicitHeight

        RowLayout {
            id: row
            spacing: 20
            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                spacing: 20
                MissionClock { now: clock.date; launch: shell.mission.launch || "" }
                WeatherCard { w: shell.weather }
            }
            CalendarCard { Layout.alignment: Qt.AlignTop; now: clock.date; cal: shell.cal }
        }
    }
}
