// Retro Orbit — live theme switching for Spotify.
// retro-theme writes retro-orbit-live.css next to Spotify's own files. This loads it when Spotify
// starts and again whenever you come back to Spotify (window focus or it becoming visible), so a
// theme switch shows up the moment you click into Spotify — with no checking in the background.
(function retroOrbitLive() {
  const ID = "retro-orbit-live";
  let last = "";
  async function load() {
    try {
      const r = await fetch("retro-orbit-live.css?t=" + Date.now(), { cache: "no-store" });
      if (!r.ok) return false;
      const css = await r.text();
      if (css !== last) {
        last = css;
        let el = document.getElementById(ID);
        if (!el) {
          el = document.createElement("style");
          el.id = ID;
          document.head.appendChild(el);
        }
        el.textContent = css;
      }
      return true;
    } catch (e) {
      return false; // Spotify still starting
    }
  }
  // At startup Spotify may not be ready for the first request: retry briefly, then stop.
  (async function first(tries) {
    if (!(await load()) && tries > 0) setTimeout(() => first(tries - 1), 2000);
  })(10);
  window.addEventListener("focus", load);
  document.addEventListener("visibilitychange", () => {
    if (document.visibilityState === "visible") load();
  });
})();
