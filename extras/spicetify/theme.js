// Retro Orbit — live theme switching for Spotify.
// retro-theme writes retro-orbit-live.css next to Spotify's own files; this checks it every
// 2 seconds and swaps the colors in place, so theme switches show up without restarting Spotify.
(function retroOrbitLive() {
  const ID = "retro-orbit-live";
  let last = "";
  async function tick() {
    try {
      const r = await fetch("retro-orbit-live.css?t=" + Date.now(), { cache: "no-store" });
      if (!r.ok) return;
      const css = await r.text();
      if (css === last) return;
      last = css;
      let el = document.getElementById(ID);
      if (!el) {
        el = document.createElement("style");
        el.id = ID;
        document.head.appendChild(el);
      }
      el.textContent = css;
    } catch (e) { /* Spotify still starting — try again next tick */ }
  }
  tick();
  setInterval(tick, 2000);
})();
