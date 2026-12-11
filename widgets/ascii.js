.pragma library
// Retro design: helpers that build the btop / ASCII card faces as Qt rich text.
// Colours come in a palette object from Card.qml (tc): k cool, y accent2, o accent, r warn, m outline, f ink.

function esc(s) {
    return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/ /g, "&nbsp;");
}
function c(color, s, bold) { return "<span style='color:" + color + (bold ? ";font-weight:800" : "") + "'>" + esc(s) + "</span>" }
function hl(bg, fg, s) { return "<span style='background-color:" + bg + ";color:" + fg + ";font-weight:800'>" + esc(s) + "</span>" }
function lines(a) { return a.join("<br>") }
// pad or cut to exactly n characters
function fit(s, n) { s = String(s); return s.length > n ? s.slice(0, n - 1) + "…" : s + " ".repeat(n - s.length) }
function left(s, n) { s = String(s); return " ".repeat(Math.max(0, n - s.length)) + s }
function rule(t, n) { return c(t.m, "─".repeat(n || 28)) }

// ■ meter, w blocks: cool → accent2 → accent → warn as it fills, outline for the rest
function meter(p, w, t) {
    const n = Math.round(Math.max(0, Math.min(100, p || 0)) / 100 * w), seg = [0, 0, 0, 0];
    for (let i = 0; i < n; i++) { const f = i / w; seg[f < 0.45 ? 0 : f < 0.7 ? 1 : f < 0.87 ? 2 : 3]++; }
    const s = k => "■".repeat(k);
    return [[t.k, seg[0]], [t.y, seg[1]], [t.o, seg[2]], [t.r, seg[3]], [t.m, w - n]]
        .filter(x => x[1] > 0).map(x => c(x[0], s(x[1]))).join("");
}

// braille graph: two samples per character, 4 dots per row; values already in dots (0 … rows*4)
function braille(data, rows) {
    const L = [0, 0x40, 0x44, 0x46, 0x47], R = [0, 0x80, 0xA0, 0xB0, 0xB8], out = [];
    for (let r = 0; r < rows; r++) {
        const base = (rows - 1 - r) * 4;
        let line = "";
        for (let i = 0; i + 1 < data.length; i += 2) {
            const h = v => Math.max(0, Math.min(4, Math.round(v - base)));
            line += String.fromCharCode(0x2800 + L[h(data[i])] + R[h(data[i + 1])]);
        }
        out.push(line);
    }
    return out;
}
// last n samples (left-padded with 0) scaled to rows*4 dots
function graph(samples, n, rows) {
    const d = samples.slice(-n), pad = new Array(Math.max(0, n - d.length)).fill(0).concat(d);
    const peak = Math.max(1024, ...pad);
    return braille(pad.map(v => v / peak * rows * 4), rows);
}

// three-row block digits for the mission clock
const F = { "0": ["█▀█", "█ █", "▀▀▀"], "1": ["▀█ ", " █ ", "▀▀▀"], "2": ["▀▀█", "█▀▀", "▀▀▀"], "3": ["▀▀█", " ▀█", "▀▀▀"],
    "4": ["█ █", "▀▀█", "  ▀"], "5": ["█▀▀", "▀▀█", "▀▀▀"], "6": ["█▀▀", "█▀█", "▀▀▀"], "7": ["▀▀█", "  █", "  ▀"],
    "8": ["█▀█", "█▀█", "▀▀▀"], "9": ["█▀█", "▀▀█", "▀▀▀"], ":": [" ", "▀", " "] };
function big(s) { return [0, 1, 2].map(r => s.split("").map(ch => (F[ch] || ["   ", "   ", "   "])[r]).join(" ")).join("\n") }

// braille world map, 36 × 9 characters from the 72 × 36 land mask; marks: [{lat, lon, color, ch}],
// path: [{lat, lon}] cells coloured `pathColor`; land in t.m
function worldMap(rows, t, marks, path, pathColor) {
    const bit = [[0x01, 0x02, 0x04, 0x40], [0x08, 0x10, 0x20, 0x80]];
    const cell = (lat, lon) => [Math.min(8, Math.max(0, Math.floor((90 - lat) / 20))), Math.min(35, Math.max(0, Math.floor((lon + 180) / 10)))];
    const color = {}, mark = {};
    for (const p of path) { const [l, x] = cell(p.lat, p.lon); color[l + "," + x] = pathColor; }
    for (const m of marks) { const [l, x] = cell(m.lat, m.lon); mark[l + "," + x] = m; }
    const out = [];
    for (let l = 0; l < 9; l++) {
        let s = "", run = "", runColor = t.m;
        const flush = () => { if (run) s += c(runColor, run); run = ""; };
        for (let x = 0; x < 36; x++) {
            const m = mark[l + "," + x];
            let ch, col;
            if (m) { ch = m.ch; col = m.color; }
            else {
                let v = 0;
                for (let dx = 0; dx < 2; dx++) for (let dy = 0; dy < 4; dy++) if (rows[l * 4 + dy][x * 2 + dx] === "#") v |= bit[dx][dy];
                col = color[l + "," + x] || t.m;
                ch = String.fromCharCode(0x2800 + (col === t.m ? v : (v | 0x24)));   // the path shows as dots through sea too
            }
            if (col !== runColor) { flush(); runColor = col; }
            run += ch;
        }
        flush();
        out.push(s);
    }
    return out;
}
