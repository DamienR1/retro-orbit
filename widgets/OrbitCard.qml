import QtQuick
import QtQuick.Layouts
import "ascii.js" as A

// Orbit tracker: the ISS over a dot-matrix world map, its ground track (past faded, next 50 min bright),
// your weather location, the sun's subpoint, and altitude / speed / distance tiles
Card {
    id: root
    cardWidth: 420
    property var iss: ({})
    property var track: []
    readonly property bool ready: iss.latitude !== undefined
    readonly property bool imperial: !!iss.imperial
    readonly property bool inRange: ready && !!iss.home && iss.home.km < iss.footprint / 2

    function dist(km) { return Math.round(imperial ? km * 0.621371 : km).toLocaleString(Qt.locale("en_US"), "f", 0) + (imperial ? " mi" : " km") }
    function latlon(lat, lon) {
        return Math.abs(lat).toFixed(1) + "°" + (lat >= 0 ? "N" : "S") + "  " + Math.abs(lon).toFixed(1) + "°" + (lon >= 0 ? "E" : "W")
    }

    RowLayout {
        Layout.fillWidth: true
        Txt { text: "ORBIT TRACKER"; font.pixelSize: 14; font.weight: Font.ExtraBold; font.letterSpacing: 1.6; Layout.fillWidth: true }
        Pill { text: "ISS · " + (!root.ready ? "ACQUIRING" : root.iss.visibility === "eclipsed" ? "IN SHADOW" : "IN SUNLIGHT") }
    }

    WorldMapBox { Layout.fillWidth: true; iss: root.iss; track: root.track }

    RowLayout {
        Layout.fillWidth: true
        Label { text: root.ready ? root.latlon(root.iss.latitude, root.iss.longitude) : (root.iss.error || "Acquiring signal…"); color: Theme.ink; Layout.fillWidth: true }
        Label { text: "◆ " + (root.ready && root.iss.home ? root.iss.home.name.toUpperCase() : "HOME") + "   ● SUN"; color: Theme.muted }
    }

    Stripe {}

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Tile { label: "ALTITUDE"; value: root.ready ? root.dist(root.iss.altitude) : "—" }
        Tile { label: "SPEED"; value: root.ready ? Math.round(root.imperial ? root.iss.velocity * 0.621371 : root.iss.velocity).toLocaleString(Qt.locale("en_US"), "f", 0) + (root.imperial ? " mph" : " km/h") : "—" }
        Tile {
            label: root.inRange ? "OVERHEAD" : "DISTANCE"
            value: root.ready && root.iss.home ? root.dist(root.iss.home.km) : "—"
            lit: root.inRange
        }
    }

    // retro face: the dot-matrix map with the track, the station and home; alt / vel / distance
    badge: "ISS · " + (!ready ? "ACQUIRING" : iss.visibility === "eclipsed" ? "IN SHADOW" : "IN SUNLIGHT")
    badgeFg: Theme.panel
    badgeBg: Theme.accent2
    retro: Component {
        ColumnLayout {
        spacing: 4
        // the new-age map (only the map): sized to the text lines below it
        WorldMapBox { Layout.fillWidth: true; iss: root.iss; track: root.track }
        Mono {
            text: {
                const t = root.tc, bar = " " + A.c(t.m, "│") + " ";
                const speed = root.ready ? Math.round(root.imperial ? root.iss.velocity * 0.621371 : root.iss.velocity).toLocaleString(Qt.locale("en_US"), "f", 0) + (root.imperial ? " mph" : " km/h") : "—";
                return A.lines(([
                    A.c(t.o, "●") + " iss  " + A.c(t.y, "●") + " " + A.esc(A.fit(root.ready && root.iss.home ? root.iss.home.name.toLowerCase() : "home", 10))
                        + A.c(t.k, root.ready ? root.latlon(root.iss.latitude, root.iss.longitude) : (root.iss.error || "acquiring signal…")),
                    A.c(t.m, "╌".repeat(36)),
                    A.c(t.k, "alt") + " " + (root.ready ? A.esc(root.dist(root.iss.altitude)) : "—") + bar + A.c(t.k, "vel") + " " + A.esc(speed),
                    A.c(t.k, "dist") + " " + (root.inRange ? A.c(t.o, "overhead") : A.esc(root.ready && root.iss.home ? root.dist(root.iss.home.km) : "—"))]));
            }
        }
        }
    }
}
