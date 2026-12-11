import QtQuick
import QtQuick.Layouts
import "ascii.js" as A
import "worldmask.js" as World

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

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: map.height + 16
        radius: Theme.retro ? 0 : 14
        color: "transparent"
        border.width: Theme.retro ? 1 : 3
        border.color: Theme.outline
        Canvas {
            id: map
            x: 8; y: 8
            width: parent.width - 16; height: width / 2
            onPaint: {
                const ctx = getContext("2d"), W = width, H = height;
                const px = lon => (lon + 180) / 360 * W, py = lat => (90 - lat) / 180 * H;
                ctx.reset();
                // land and sea as a dot matrix
                const cw = W / 72, ch = H / 36;
                for (let r = 0; r < 36; r++) for (let c = 0; c < 72; c++) {
                    const land = World.rows[r][c] === "#";
                    ctx.fillStyle = land ? Qt.alpha(Theme.ink, 0.55) : Qt.alpha(Theme.ink, 0.10);
                    ctx.beginPath(); ctx.arc((c + 0.5) * cw, (r + 0.5) * ch, land ? 1.7 : 1.1, 0, 2 * Math.PI); ctx.fill();
                }
                // ground track: points 10 min apart, joined along great circles, split at the date line
                const t = root.track, nowS = Date.now() / 1000;
                const vec = p => { const a = p.lat * Math.PI / 180, b = p.lon * Math.PI / 180; return [Math.cos(a) * Math.cos(b), Math.cos(a) * Math.sin(b), Math.sin(a)] };
                const pts = [];
                for (let i = 0; i + 1 < t.length; i++) {
                    const a = vec(t[i]), b = vec(t[i + 1]);
                    for (let k = 0; k < 12; k++) {
                        const f = k / 12, v = [0, 1, 2].map(j => a[j] * (1 - f) + b[j] * f), n = Math.hypot(v[0], v[1], v[2]);
                        pts.push({ lat: Math.asin(v[2] / n) * 180 / Math.PI, lon: Math.atan2(v[1], v[0]) * 180 / Math.PI, t: t[i].t + f * (t[i + 1].t - t[i].t) });
                    }
                }
                if (t.length) pts.push(t[t.length - 1]);
                ctx.lineWidth = 2.5; ctx.lineCap = "round"; ctx.lineJoin = "round";
                const cur = root.ready ? [{ lat: root.iss.latitude, lon: root.iss.longitude, t: nowS }] : [];
                for (const past of [true, false]) {
                    // both halves meet at the station's live position
                    const seg = past ? pts.filter(p => p.t < nowS).concat(cur) : cur.concat(pts.filter(p => p.t > nowS));
                    ctx.strokeStyle = past ? Qt.alpha(Theme.accent, 0.35) : Theme.accent;
                    ctx.beginPath();
                    let prev = null;
                    for (const p of seg) {
                        const x = px(p.lon), y = py(p.lat);
                        if (prev !== null && Math.abs(x - prev) < W / 2) ctx.lineTo(x, y); else ctx.moveTo(x, y);
                        prev = x;
                    }
                    ctx.stroke();
                }
                // sun subpoint
                if (root.ready) {
                    ctx.fillStyle = Theme.accent2; ctx.strokeStyle = Theme.outline; ctx.lineWidth = 2;
                    ctx.beginPath(); ctx.arc(px(root.iss.solar_lon), py(root.iss.solar_lat), 5, 0, 2 * Math.PI); ctx.fill(); ctx.stroke();
                }
                // home
                if (root.ready && root.iss.home) {
                    const hx = px(root.iss.home.lon), hy = py(root.iss.home.lat);
                    ctx.fillStyle = Theme.cool; ctx.strokeStyle = Theme.outline; ctx.lineWidth = 2;
                    ctx.beginPath(); ctx.moveTo(hx, hy - 6); ctx.lineTo(hx + 6, hy); ctx.lineTo(hx, hy + 6); ctx.lineTo(hx - 6, hy); ctx.closePath(); ctx.fill(); ctx.stroke();
                }
                // the station
                if (root.ready) {
                    const x = px(root.iss.longitude), y = py(root.iss.latitude);
                    ctx.strokeStyle = Qt.alpha(Theme.warn, 0.45); ctx.lineWidth = 2;
                    ctx.beginPath(); ctx.arc(x, y, 12, 0, 2 * Math.PI); ctx.stroke();
                    ctx.fillStyle = Theme.warn; ctx.strokeStyle = Theme.outline; ctx.lineWidth = 2.5;
                    ctx.beginPath(); ctx.arc(x, y, 6.5, 0, 2 * Math.PI); ctx.fill(); ctx.stroke();
                }
            }
        }
    }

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

    onIssChanged: map.requestPaint()
    onTrackChanged: map.requestPaint()
    // retro face: braille world map with the next 50 min of track, the station and home; alt / vel / distance
    frame: Theme.cool
    badge: "ISS · " + (!ready ? "ACQUIRING" : iss.visibility === "eclipsed" ? "IN SHADOW" : "IN SUNLIGHT")
    badgeFg: Theme.panel
    badgeBg: Theme.accent2
    retro: Component {
        ColumnLayout {
        spacing: 4
        Mono {
            art: true
            text: {
                const t = root.tc, nowS = Date.now() / 1000, path = [], marks = [], tr = root.track;
                // future track, 12 steps between the 10-min points so it reads as a line
                for (let i = 0; i + 1 < tr.length; i++) {
                    if (tr[i + 1].t < nowS) continue;
                    let a = tr[i], b = tr[i + 1], dl = b.lon - a.lon;
                    if (dl > 180) dl -= 360; else if (dl < -180) dl += 360;
                    for (let k = 0; k < 12; k++) { const f = k / 12, lon = a.lon + dl * f; path.push({ lat: a.lat + (b.lat - a.lat) * f, lon: ((lon + 540) % 360) - 180 }); }
                }
                if (root.ready && root.iss.home) marks.push({ lat: root.iss.home.lat, lon: root.iss.home.lon, color: t.y, ch: "●" });
                if (root.ready) marks.push({ lat: root.iss.latitude, lon: root.iss.longitude, color: t.o, ch: "●" });
                return A.lines(A.worldMap(World.rows, t, marks, path, t.o));
            }
        }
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
