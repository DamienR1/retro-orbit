// Retro Orbit desktop widgets as an Omarchy service plugin (orbit.widgets).
// Same cards as widgets/shell.qml on plain Arch: mission clock, weather, calendar, telemetry,
// Proxmox, Hermes, Home Assistant and the ISS tracker, shown on the main monitor while its workspace has no
// windows. The card files are copied in from retro-orbit/widgets by install-omarchy.sh.
// Edit mode (move with left-drag, resize with right-drag): Super+Alt+W, or
// `omarchy-shell orbit-widgets toggle`. Hide a card: its key on a line of
// ~/.config/retro-orbit/widgets-hidden (clock, weather, calendar, telemetry, proxmox, hermes, home, orbit).
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

Item {
    id: shell
    // set by omarchy-shell
    property var manifest: null
    property var settings: ({})
    property var mission: ({})
    property var weather: ({})
    property var cal: ({ configured: false, days: [], today: [] })
    property var tele: ({})
    property var pve: ({})
    property var herm: ({})
    property var home: ({})
    property var issNow: ({})
    property var issTrack: []

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // main monitor = Hyprland's monitor 0 (the laptop panel on a laptop)
    readonly property var mainMonitor: Hyprland.monitors.values.find(m => m.id === 0) ?? Hyprland.monitors.values[0] ?? null
    readonly property var mainWorkspace: mainMonitor ? mainMonitor.activeWorkspace : null
    readonly property bool workspaceEmpty: !mainWorkspace || mainWorkspace.toplevels.values.length === 0
    // "off" in ~/.config/retro-orbit/widgets hides the cards (orbit-setup widgets on|off|toggle)
    property bool widgetsOn: true
    FileView {
        path: Quickshell.env("HOME") + "/.config/retro-orbit/widgets"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: shell.widgetsOn = text().trim() !== "off"
        onLoadFailed: shell.widgetsOn = true
    }
    // blackout: "on" in ~/.config/retro-orbit/blackout (orbit-setup blackout on|off|toggle);
    // the Retro Orbit bar reads the same file and keeps the plain Omarchy bar's text light
    property bool blackoutOn: false
    FileView {
        path: Quickshell.env("HOME") + "/.config/retro-orbit/blackout"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: shell.blackoutOn = text().trim() === "on"
        onLoadFailed: shell.blackoutOn = false
    }

    // notification beep (notify-sound.py: Do Not Disturb, low urgency and .sounds-off stay quiet)
    Process {
        id: beep
        command: ["python3", "-I", String(Qt.resolvedUrl("notify-sound.py")).replace(/^file:\/\//, "")]
        running: true
        onExited: beepRestart.start()
    }
    Timer { id: beepRestart; interval: 5000; onTriggered: beep.running = true }
    readonly property bool cardsVisible: widgetsOn && workspaceEmpty

    readonly property string dataScript: String(Qt.resolvedUrl("data.py")).replace(/^file:\/\//, "")

    component Feed: Process {
        property string what
        property var sink
        command: ["python3", "-I", shell.dataScript, what]
        running: shell.widgetsOn
        stdout: StdioCollector {
            onStreamFinished: { try { sink(JSON.parse(text)) } catch (e) { console.warn("retro-widgets:", what, e) } }
        }
    }
    Feed { id: missionFeed; what: "mission"; sink: v => shell.mission = v }
    Feed { id: weatherFeed; what: "weather"; sink: v => shell.weather = v }
    Feed { id: calFeed; what: "calendar"; sink: v => shell.cal = v }
    Feed { id: pveFeed; what: "proxmox"; sink: v => shell.pve = v }
    Feed { id: hermFeed; what: "hermes"; sink: v => shell.herm = v }
    Feed { id: homeFeed; what: "home"; sink: v => shell.home = v }
    // a click on the Home Assistant card; its feed is read again once the switch is done
    Process {
        id: homeSwitch
        property string entity
        command: ["python3", "-I", shell.dataScript, "hometoggle", entity]
        onExited: homeFeed.running = true
    }
    // keep the last good position when one fetch fails
    Feed { id: issFeed; what: "iss"; sink: v => { if (!v.error || shell.issNow.latitude === undefined) shell.issNow = v } }
    Feed { id: trackFeed; what: "isstrack"; sink: v => { if (v.points) shell.issTrack = v.points } }

    // telemetry streams one JSON line every 2 s; restart it if it ever exits
    Process {
        id: teleFeed
        command: ["python3", "-I", shell.dataScript, "telemetry"]
        running: shell.widgetsOn
        stdout: SplitParser { onRead: line => { try { shell.tele = JSON.parse(line) } catch (e) {} } }
        onExited: if (shell.widgetsOn) teleRestart.start()
    }
    Timer { id: teleRestart; interval: 5000; onTriggered: teleFeed.running = true }

    Timer { interval: 15 * 60 * 1000; running: shell.widgetsOn; repeat: true; onTriggered: weatherFeed.running = true }
    Timer { interval: 10 * 60 * 1000; running: shell.widgetsOn; repeat: true; onTriggered: calFeed.running = true }
    Timer { interval: 30 * 1000; running: shell.cardsVisible && shell.shown("proxmox"); repeat: true; triggeredOnStart: true; onTriggered: pveFeed.running = true }
    Timer { interval: 30 * 1000; running: shell.cardsVisible && shell.shown("hermes"); repeat: true; triggeredOnStart: true; onTriggered: hermFeed.running = true }
    Timer { interval: 15 * 1000; running: shell.cardsVisible && shell.shown("home") && shell.home.configured !== false; repeat: true; triggeredOnStart: true; onTriggered: homeFeed.running = true }
    Timer { interval: 10 * 1000; running: shell.cardsVisible && shell.shown("orbit"); repeat: true; triggeredOnStart: true; onTriggered: issFeed.running = true }
    Timer { interval: 5 * 60 * 1000; running: shell.cardsVisible && shell.shown("orbit"); repeat: true; triggeredOnStart: true; onTriggered: trackFeed.running = true }
    // a new day: re-read today's agenda right after midnight
    property int day: clock.date.getDate()
    onDayChanged: calFeed.running = true

    // cards turned off in the picker (retro-theme --widgets): one key per line
    property var hiddenKeys: []
    function shown(key) { return !hiddenKeys.includes(key) }
    FileView {
        path: Quickshell.env("HOME") + "/.config/retro-orbit/widgets-hidden"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: shell.hiddenKeys = text().split("\n").map(l => l.trim()).filter(l => l)
        onLoadFailed: shell.hiddenKeys = ["hermes"]   // no file yet: only people who run Hermes want its card
    }

    // saved widget positions (drag a card to move it; retro-theme --widgets reset forgets them)
    FileView {
        id: layoutFile
        path: Quickshell.env("HOME") + "/.config/retro-orbit/widgets-layout.json"
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        JsonAdapter {
            id: saved
            property var clock: null
            property var weather: null
            property var calendar: null
            property var telemetry: null
            property var proxmox: null
            property var hermes: null
            property var home: null
            property var orbit: null
        }
    }

    // blackout: a black sheet above the wallpaper and below windows, per monitor, shown while
    // that monitor's workspace has windows (Bottom layer, input passes through)
    Variants {
        model: shell.blackoutOn ? Quickshell.screens : []
        PanelWindow {
            id: sheet
            required property var modelData
            screen: modelData
            readonly property var mon: Hyprland.monitors.values.find(m => m.name === modelData.name) ?? null
            readonly property bool busy: !!mon && !!mon.activeWorkspace && mon.activeWorkspace.toplevels.values.length > 0
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "retro-blackout"
            color: "transparent"
            mask: Region {}
            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: sheet.busy ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }
        }
    }

    // edit mode: Super+Alt+W calls `toggle` (Hyprland keybind); `edit true|false` sets it directly
    property bool editing: false
    readonly property int grid: 24
    IpcHandler {
        target: "orbit-widgets"
        function edit(on: bool): void { shell.editing = on }
        function toggle(): void { shell.editing = !shell.editing }
        // re-read every card's data now (orbit-setup runs it after a change)
        function refresh(): void {
            for (const f of [missionFeed, weatherFeed, calFeed, pveFeed, hermFeed, homeFeed, issFeed, trackFeed]) f.running = true
        }
    }

    // dot grid behind the cards while editing (Background layer, input passes through)
    PanelWindow {
        screen: shell.mainScreen
        visible: shell.editing && shell.cardsVisible
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "retro-widgets-grid"
        color: "transparent"
        mask: Region {}
        Canvas {
            anchors.fill: parent
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                ctx.fillStyle = Qt.alpha(Theme.cream, 0.35);
                for (let x = 0; x < width; x += shell.grid)
                    for (let y = 0; y < height; y += shell.grid)
                        ctx.fillRect(x - 1, y - 1, 2, 2);
            }
        }
    }

    readonly property var mainScreen: Quickshell.screens.find(s => mainMonitor && s.name === mainMonitor.name) ?? Quickshell.screens[0]
    readonly property int screenW: mainScreen ? mainScreen.width : 1920
    // default spots: clock and weather stacked, calendar to their right, top-right of the screen
    // (384 = the cards' 380px rounded up to the grid; one grid square between them)
    readonly property int calX: Math.floor((screenW - 384 - grid) / grid) * grid
    readonly property int colX: calX - grid - 384
    // narrow screens (under ~1,730 px): one column left of the clock instead of two
    readonly property bool wide: colX - 2 * (grid + 432) >= 0
    readonly property int leftX: wide ? colX - 2 * (grid + 432) : Math.max(0, colX - grid - 432)

    Floating {
        id: clockWin
        screen: shell.mainScreen; visible: shell.cardsVisible && shell.shown(key); editing: shell.editing; grid: shell.grid
        layout: saved; key: "clock"; defaultX: shell.colX; defaultY: 72
        MissionClock { id: clockCard; now: clock.date; launch: shell.mission.launch || "" }
    }
    Floating {
        screen: shell.mainScreen; visible: shell.cardsVisible && shell.shown(key); editing: shell.editing; grid: shell.grid
        layout: saved; key: "weather"; defaultX: shell.colX; defaultY: 72 + clockWin.implicitHeight + shell.grid
        WeatherCard { w: shell.weather }
    }
    Floating {
        id: calWin
        screen: shell.mainScreen; visible: shell.cardsVisible && shell.shown(key); editing: shell.editing; grid: shell.grid
        layout: saved; key: "calendar"; defaultX: shell.calX; defaultY: 72
        CalendarCard { now: clock.date; cal: shell.cal }
    }
    Floating {
        screen: shell.mainScreen; visible: shell.cardsVisible && shell.shown(key); editing: shell.editing; grid: shell.grid
        layout: saved; key: "telemetry"; defaultX: shell.calX; defaultY: 72 + calWin.implicitHeight + shell.grid
        TelemetryCard { t: shell.tele }
    }
    Floating {
        // hidden until a node is connected (retro-orbit proxmox): unconnected it is only a placeholder
        screen: shell.mainScreen; visible: shell.cardsVisible && shell.shown(key) && (shell.editing || !(shell.pve && shell.pve.configured === false))
        editing: shell.editing; grid: shell.grid
        layout: saved; key: "proxmox"; defaultX: shell.wide ? shell.colX - shell.grid - 432 : shell.leftX
        defaultY: shell.wide ? 72 : 72 + orbitWin.implicitHeight + hermWin.implicitHeight + 2 * shell.grid
        ProxmoxCard { p: shell.pve }
    }
    Floating {
        id: orbitWin
        screen: shell.mainScreen; visible: shell.cardsVisible && shell.shown(key); editing: shell.editing; grid: shell.grid
        layout: saved; key: "orbit"; defaultX: shell.leftX; defaultY: 72
        OrbitCard { iss: shell.issNow; track: shell.issTrack }
    }
    Floating {
        id: hermWin
        screen: shell.mainScreen; visible: shell.cardsVisible && shell.shown(key); editing: shell.editing; grid: shell.grid
        layout: saved; key: "hermes"; defaultX: shell.leftX; defaultY: 72 + orbitWin.implicitHeight + shell.grid
        HermesCard { h: shell.herm; now: clock.date }
    }
    Floating {
        // hidden until connected (orbit-setup home), like Proxmox
        screen: shell.mainScreen; visible: shell.cardsVisible && shell.shown(key) && (shell.editing || (shell.home.configured !== undefined && shell.home.configured !== false))
        editing: shell.editing; grid: shell.grid
        layout: saved; key: "home"; defaultX: shell.leftX; defaultY: 72 + orbitWin.implicitHeight + hermWin.implicitHeight + 2 * shell.grid
        HomeCard {
            h: shell.home; busy: homeSwitch.running ? homeSwitch.entity : ""
            onToggled: id => { if (!homeSwitch.running) { homeSwitch.entity = id; homeSwitch.running = true } }
        }
    }
}
