# Retro Orbit — a space-age Hyprland rice

A complete space-age desktop for Arch Linux: sticker-style top bar, starfield wallpapers with sweeping
stripes and an ORBIT mission badge, matching lock, login, logout and boot screens, notifications, apps,
cursors, folder icons, sounds, window animations — and nine color themes you switch with one click.

Retro Orbit is the whole desktop: it ships its own Hyprland config (Lua), keybinds, bar, menus and helper
scripts. The setup command below installs Hyprland and every package it needs, then Retro Orbit.

| Theme | Look |
|---|---|
| `orbit` | Cream sticker bar with a navy outline. Deep navy starfield with sky blue, mustard, orange and red stripes |
| `expedition` | Cream sticker bar with a gray outline. Royal blue starfield with cream, mustard, orange and red stripes |
| `red-planet` | Navy sticker bar with a red outline. Dark starfield with a red glow and cream, orange, Mars red and dark red stripes |
| `nebula` | Lavender sticker bar with a deep purple outline. Purple starfield with periwinkle, peach, pink and orchid stripes |
| `aurora` | Pale green sticker bar with a forest outline. Deep green starfield with mint, gold, emerald and forest stripes |
| `earthrise` | Off-white sticker bar with an ocean-blue outline. Ocean navy starfield with sky, ocean blue, land green and forest stripes |
| `solar` | Golden yellow sticker bar with a dark outline. Warm near-black starfield with cream, yellow, amber and burnt orange stripes |
| `stardust` | Pale pink sticker bar with a plum outline. Dark plum starfield with blush, pink, hot pink and raspberry stripes |
| `eclipse` | Light gray sticker bar with a black outline. Charcoal starfield with white, silver, gray and charcoal stripes — fully black and white |

---

## On Omarchy 4.6

The guide below is for plain Arch. On Omarchy, Retro Orbit adds its themes, bar, desktop widgets, cursors and menu
entries to the desktop you have:

```bash
git clone https://github.com/DamienR1/retro-orbit ~/retro-orbit
~/retro-orbit/omarchy/install-omarchy.sh
```

| Command | Does |
|---|---|
| `orbit-setup update` | Get the newest Retro Orbit and install it; your theme, bar and settings stay (menu: Setup → Retro Orbit → Update) |
| `orbit-setup uninstall` | Remove it and put back your earlier theme, wallpaper, bar, prompt, cursor and app themes. `--purge` also deletes your settings |
| `orbit-setup spotify` | Let Spicetify theme Spotify (once, and again after a Spotify update) |
| `omarchy/boot-splash.sh` | The boot splash; `boot-splash.sh restore` takes it off again |
| `omarchy/export-plugins.sh <folder>` | The bar, stats and widgets as separate plugin repos for Omarchy's plugin page |

---

## Full install guide

### Part 1 — Install Arch Linux

Install Arch with the guided installer (`archinstall` on the Arch ISO). Pick:

| Setting | Choose |
|---|---|
| Bootloader | **GRUB** (needed for the themed boot menu + boot splash; anything else works, just without those) |
| Disk configuration | **btrfs** with the default subvolumes (needed for snapshots before updates) |
| Disk encryption | **LUKS** (recommended): a lost or stolen PC can't be read. You type a passphrase at every boot. It can only be set up now: adding it later means reinstalling |
| Profile | **Minimal** (no desktop — Hyprland comes in Part 2) |
| Audio | **Pipewire** |
| Network | **NetworkManager** |
| User | Your own user, with **sudo / superuser** rights |
| Additional packages | `git curl` |

Reboot into the new system and log in on the text console as your user.
(Connect to Wi-Fi with `nmtui` if you need to.)

> Already have Arch with Hyprland (KoolDots or anything else)? Part 2 works too: your current `~/.config/hypr`
> is backed up to `~/.config/retro-orbit-backup-<date>/` and replaced.

### Part 2 — Run one command

```bash
curl -fsSL https://raw.githubusercontent.com/DamienR1/retro-orbit/main/setup.sh | bash
```

Prefer checkboxes? The installer shows menus for the theme, design, bar layout and every extra,
then a review screen, and runs the same setup with your answers (works on a bare console too):

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/DamienR1/retro-orbit/main/installer.sh)
```

Its **apps** step offers optional programs (browsers, Discord, Obsidian, Steam, media and file tools, Docker,
Tailscale, …) from `apps.list`, and its **ai** step offers AI tools from `ai.list`: Ollama (CUDA / ROCm build
picked for your GPU) with an optional starter model, Hermes Agent, herdr, Claude Code, Codex CLI, Gemini CLI,
opencode and aider. None of them asks for an API key during setup; each signs in the first time you run it.
Add a line to either file to offer another one. The **extras** step comes after the app steps: the terminal
greeting (orbit-fetch, pokéfetch or nothing), starship, and the app themes Spicetify, Vencord and Millennium,
which require Spotify, Discord and Steam respectively.
Your answers are saved in `~/.config/retro-orbit/install-picks`.

`setup.sh` on its own runs in three steps and asks before anything optional:

1. **Hyprland and packages** — Hyprland, Waybar, rofi, swaync, kitty, Thunar, PipeWire, fonts and the rest
   from the Arch repos, `wlogout` from the AUR (it installs `yay` if you have no AUR helper), and the SDDM
   login screen. No questions; a few minutes on a fresh install.
2. **Retro Orbit** — asks which theme to start with, installs everything, and applies it.
3. **Extras** — each one is a yes/no question:

| Extra | What it does | Needs |
|---|---|---|
| Login screen | Themes the SDDM login screen; follows every theme switch | your password |
| Apps | Thunar, settings and other GTK/Qt apps use the theme colors | your password |
| Boot screens | Pick any of: themed GRUB menu, animated Plymouth boot splash, badge boot logo; they follow theme switches | GRUB, your password |
| System snapshots | Saves the system before and after every pacman update (keeps 10); boot an older one from the GRUB menu if an update breaks something. Your `/home` is never touched. See [System snapshots](#system-snapshots) | btrfs root, GRUB, your password |
| Animate | Drifting stars behind the stripes (new age) or the turning ASCII planet (retro), only while charging | installs `mpvpaper` (prebuilt, AUR as fallback) |
| Spotify | Installs Spotify + Spicetify with the Retro Orbit look | open Spotify once, then `retro-theme --spotify` |
| Starship prompt | The shell prompt in the theme's colors (open a new terminal afterwards) | installs `starship`, your password |
| Desktop widgets | Clock, weather, calendar, telemetry, Proxmox, ISS and Hermes cards on empty workspaces; see [Desktop widgets](#desktop-widgets). The installer also asks for your city and calendar link for them | your password |
| Wallpaper picker | Your own wallpaper per theme, from `~/Wallpapers` (a folder to drop images in, also in Thunar's sidebar); see [Wallpapers, colors and fonts](#wallpapers-colors-and-fonts) | — |
| Theme previews | The theme picker as a grid of preview cards (wallpaper + colors) | — |
| Colors from wallpaper | A **Custom** theme with colors taken from any wallpaper | — |
| Extra fonts | 8 more Nerd Fonts (Fira Code, Iosevka, Hack, Cascadia, IBM Plex, Victor, Meslo, Source Code Pro) for the font switcher | about 150 MB |
| Browser colors | Chromium, Brave and Chrome toolbars follow the theme (they say "managed by your organization") | your password once |
| Power profiles | power-saver / balanced / performance from the bar and the control center | installs `power-profiles-daemon` (not next to TLP) |

Start on a particular theme: `… | bash -s -- nebula`. Accept every extra without questions: `… | bash -s -- --yes`.

### Part 3 — Reboot

Reboot, log in on the themed login screen, and you're in. Click **◐** at the right end of the top bar to
switch themes — the bar, wallpaper, terminal, menus, lock/login/boot screens, apps, Spotify and Discord all change together.

### Updating

Run the Part 2 command again. It updates Retro Orbit, keeps your theme, and only asks about extras you
haven't set up yet.

Said no to an extra before, or want to see everything that's been added since? Ask about every extra you haven't
turned on again:

```bash
curl -fsSL https://raw.githubusercontent.com/DamienR1/retro-orbit/main/setup.sh | bash -s -- --reask
```

### Everyday commands

| Command | Does |
|---|---|
| `retro-orbit` | Every action as a command: `retro-orbit theme set aurora`, `retro-orbit toggle dnd`, `retro-orbit bar layout btop`, … (`retro-orbit` alone lists them) |
| `retro-orbit toggle` | Show night light, do not disturb, stay awake, bar auto-hide, sounds, widgets and animated wallpaper, on or off |
| `retro-theme` / the ◐ button | Pick a theme from a menu (right-click ◐: the Retro Orbit menu) |
| `retro-theme aurora` | Switch straight to a theme |
| `retro-theme --list` | List themes |
| `retro-theme --autohide on` / `off` | Hide the bar on empty workspaces (also ◐ → Hide bar on empty workspaces) |
| `retro-theme --live on` / `off` | Animated wallpaper on/off: stars (new age) or planet (retro); only plays on the charger |
| `retro-theme --fuel test` | Hear the low-battery and docking alerts |
| `retro-theme --discord` | (Re)apply the Discord theme (Vencord / Vesktop) |
| `retro-theme --spotify` | Theme Spotify (after installing Spicetify) |
| `retro-theme --obsidian ~/Vault` | Obsidian in the theme colors (a CSS snippet in that vault, turned on for you; follows theme switches). `--obsidian all`: every vault, new ones too. `--obsidian off` removes it |
| `retro-theme --snapshots` | Set up system snapshots (if you skipped them in setup) |
| `retro-theme --help` | Every option, including all the `--restore-…` undo commands |

---

## Reference

### Design (new age / retro)

Two looks share the same nine themes. **New age** is the original: wallpaper stripes, sticker badges, rounded panels.
**Retro** is a btop / ASCII-art look: an ASCII ringed planet on the theme's darkest shade, square corners, no stripes,
pixel-art folder and logout icons, an ASCII boot menu, and a badge that is only the 4-point star, ORBIT and five dots.
Switch with the top item of the ◐ menu, or `retro-theme --design retro` (back with `--design new-age`).
Each design has its own bar layouts (SUPER+ALT+B shows only the current design's): new age has Classic, Islands,
Patches and Split; retro has **btop** (one framed bar with ■ meters) and **Panels** (three square boxes).
Cursors and sound effects are shared. If the boot screens are themed, `retro-theme --design` re-applies them for you.
The retro files live in `variants/retro/`; rebuild them with `python3 variants/make_retro.py`
(needs rsvg-convert and ImageMagick).

### Mission badge

The wallpapers, lock, login and logout screens, boot menu, boot splash and early-boot logo all carry a mission
badge that says **ORBIT**. To rebuild the new age badge images after editing them, run `python3 variants/make.py`
in the repo and copy `variants/orbit/` over the repo.

### Bar layouts

Pick one with **SUPER + ALT + B** or ◐ → **Bar layout…** (it stays put when you switch themes), or run `retro-theme --layout islands` (`classic`, `islands`, `patches`, `split` on new age; `btop`, `panels` on retro). Every layout works with all nine themes.

| Layout | Look |
|---|---|
| `TOP-Retro-Orbit` | The classic: one sticker bar across the top |
| `TOP-Retro-Islands` | Three floating stickers — workspaces, the clock (with a stripe tab), and stats + controls |
| `TOP-Retro-Patches` | Every module is its own little sticker; round workspace patches; big clock patch |
| `TOP-Retro-Split` | A slim strip on top (clock + stats) and a floating dock at the bottom (workspaces, tray, battery, volume) |

RAM shows as a percentage; click it to see GB used.

### Laptop screens

On a laptop's built-in screen (`eDP-1`, `eDP-2` or `LVDS-1`) the bar draws smaller: 12px text, tighter workspace buttons and 2px outlines. Waybar tags each bar with its screen's name, so an external monitor plugged into the same laptop keeps the full-size bar. The rules sit at the end of `templates/waybar-style.css`.

### Keys

| Keys | Does |
|---|---|
| SUPER + Return / E / D | Terminal / files / app launcher |
| SUPER + SPACE | The Retro Orbit menu: apps, appearance, toggles, capture, setup, system |
| SUPER + ALT + B | Bar layout |
| SUPER + ALT + V | Clipboard history |
| SUPER + H | Every keybind, searchable |
| SUPER + Q / SHIFT + SPACE / F | Close / float / maximize the window |
| SUPER + 1–0, SUPER + SHIFT + 1–0 | Go to / move the window to a workspace |
| SUPER + SHIFT + Print, SUPER + SHIFT + S | Screenshot of an area (saved and copied) |
| CTRL + ALT + L / P | Lock / logout menu |
| SUPER + N | Night light |
| SUPER + C / SUPER + A | Control center / workspace overview |

Your own binds and settings go in `~/.config/hypr/user.lua`, monitors in `~/.config/hypr/monitors.lua`;
updates never overwrite those two.

The `TOP-Retro-Orbit` layout is one solid pill-shaped "sticker" bar with a thick outline. It shows workspaces, the tray, date and time, system stats and wifi download and upload speed:

- **Left:** layout, Arch menu, workspaces, notifications and the tray. The active workspace is a colored pill with its app icons, the others are filled dots, and empty ones are outlined dots.
- **Center:** the full date and time (`Friday 27.11.2026 - 16:48`).
- **Right:** wifi ↓/↑ speed, cpu, ram, temp, disk, brightness, battery, audio and night light. Hover over the speed for the network name and signal, or right-click it for the network menu.

It adds a ◐ button at the far right.

### App launcher (SUPER+D)

SUPER+D and the Arch button on the bar open the Mission Control launcher: a 4×3 grid of sticker app tiles, with Apps / Run / Windows tabs beside the search pill, key hints and the mission stripe along the bottom. Its theme is `~/.config/hypr/rofi/retro-launcher.rasi`, re-rendered in the current theme's colors on every switch. Every other rofi menu keeps the list theme. The launcher runs `~/.config/retro-orbit/launcher.sh`.

### Clipboard history (SUPER+ALT+V)

SUPER+ALT+V opens the clipboard logbook: the launcher's sticker look around a list of copied entries (from `cliphist`). Enter copies an entry back, Ctrl+Del deletes it and Alt+Del clears the whole history. Its theme is `~/.config/hypr/rofi/retro-clipboard.rasi`, and it runs `~/.config/retro-orbit/clipboard.sh`.

### Audio visualizer (cava)

cava's bars climb the theme's mission stripe, bottom to top (sky, mustard, orange, red on Orbit). retro-theme rewrites the gradient in `~/.config/cava/config` right after the wallust pass on each switch, and open cava windows recolor live. The Islands bar also shows a small visualizer in the theme's accent color beside the clock.

### Desktop widgets

Seven sticker cards on the main monitor (Hyprland's monitor 0, the built-in screen on a laptop), shown only while its current workspace has no windows: a **mission clock** (days since Arch was installed, big time, date, day of the year, week and launch date), **surface conditions** (current weather, high/low, wind, humidity and a five-day strip) a **calendar** (month grid with event dots and today's agenda), **telemetry** (CPU, RAM, CPU temperature and disk dials, plus a scrolling network graph), a **Proxmox cluster** card (quorum, CPU/RAM/uptime/guests per node, LXC container total, biggest storage pool, last backup), an **ISS orbit tracker** (the station on a dot-matrix world map with its ground track, your weather location and the sun's subpoint; altitude, speed and distance from you) and **Hermes status** (gateway and Ollama lights, the last session, today's chats and tokens, the next scheduled job). The cluster card reads over SSH: put `user@host` of one node in `~/.config/retro-orbit/proxmox.host` (key login, no password prompt); it refreshes every 30 s, only while the cards are visible. The orbit tracker asks [wheretheiss.at](https://wheretheiss.at) for the position every 10 s (no account); the distance to you is worked out locally, so your location isn't sent. Hermes status reads `~/.hermes` and the local Ollama API only. To hide Waybar on empty workspaces too, turn on ◐ → Hide bar on empty workspaces (`retro-theme --autohide on`). Waybar can only hide every bar at once, so on two monitors both bars hide together. Press **Super + M** to edit them (again to finish): a dot grid appears, **left-drag** moves a card (snapping to the 24px grid) and **left-drag the round grip** in a card's bottom-right corner (or right-drag anywhere on it) scales it (60–160%); the grip is easier on a touchpad. Each card remembers its spot and size (in `~/.config/retro-orbit/widgets-layout.json`). They're a quickshell config in `~/.config/retro-orbit/widgets` and recolor with every theme switch.

```
retro-theme --widgets on           # start them now and at every login
retro-theme --widgets off
retro-theme --widgets reset        # put them back in their default spots
retro-theme --widgets              # menu: all widgets on/off, and show or hide each card
retro-theme --widgets hide proxmox # or show; cards: clock weather calendar telemetry proxmox orbit hermes
retro-orbit widgets location     # search a city for the weather and ISS cards (also SUPER+SPACE → Setup)
retro-orbit widgets calendar     # paste your iCal link, checked before it's saved (also SUPER+SPACE → Setup)
retro-theme --calendar '<link>'    # Google Calendar: Settings > your calendar > Secret address in iCal format
retro-theme --calendar off
```

**Black background behind windows** (theme picker, or `retro-theme --blackout on|off`): the wallpaper fades to black on any monitor whose workspace has windows, and comes back on empty ones. It works with or without the widgets (it needs `quickshell`). The same menu is in the theme picker as **Desktop widgets…**. Hidden cards are listed in `~/.config/retro-orbit/widgets-hidden` and disappear or come back right away. The widgets run under a small supervisor (`widgets/run.sh`) that starts them again whenever something closes them, such as a crash or `pkill qs`.

Weather comes from [Open-Meteo](https://open-meteo.com) (no account) for the location and units in `~/.config/waybar-weather`. The calendar link is private, so it's kept only in `~/.config/retro-orbit/calendar.url`, readable by you alone. Repeating events show on their first date only.

### Shell prompt (starship)

With [starship](https://starship.rs) installed (`sudo pacman -S starship`), zsh uses a Retro prompt: rounded sticker blocks for the user, the folder and git, in the current theme's colors. retro-theme rewrites `~/.config/starship.toml` on each switch as long as its first line is the `# Retro Orbit prompt` header; delete that line to keep your own edits. Without starship, the oh-my-zsh prompt stays.

### Logout screen (wlogout)

Each Retro wlogout theme shows the matching wallpaper, dimmed, with six round sticker buttons: Lock, Reboot, Shutdown, Logout, Suspend and Hibernate. The hovered or selected button fills with the theme's accent color. The keyboard shortcuts (L, R, S, E, U, H) work as usual. To rebuild the button images after editing colors, run `python3 wlogout/generate.py` in the repo.

### Lock screen (hyprlock)

The lock screen follows the active Retro theme. It shows the current wallpaper, lightly blurred, with a large cream clock and the date and username below it. The password field is a sticker pill: it turns the theme's mustard while checking and red on a wrong password, and caps lock gets its own color. Battery and uptime sit in a pill in the bottom-right corner.

The lock screen you had before Retro Orbit is saved the first time. Run `retro-theme --restore-lock` to put it back. It stays until your next Retro theme switch.

### Login screen (SDDM)

`setup.sh` themes the login screen for you (it asks for your password, because SDDM's theme lives in a system folder). If you installed with `install.sh` only, turn it on once:

```bash
retro-theme --login
```

It updates JaKooLit's `simple_sddm_2` theme settings to match: the current Retro wallpaper (dimmed, no blur), a cream clock and date, pill-shaped fields, an accent-colored Login button, and the form centered. The power-button labels are smaller and spaced so they don't touch. Only the theme's settings file and background change, never its code, so JaKooLit updates won't break it.

`--login` asks for your password once. It moves the login screen's settings and background into `/var/lib/retro-orbit/sddm` (owned by you, readable by the login screen) and links them from the theme folder. After that, every theme switch updates the login screen automatically, with no password. Run `retro-theme --restore-login` to put the original back.

### Boot screens (GRUB + Plymouth)

There are three separate boot pieces. Setup asks about each one; they need your password, because they change boot settings.

- **Boot menu (`grub`):** The current theme's wallpaper (dimmed), "Select launch vehicle", boot entries with the selected one in a sticker pill, a "Launch in N s" countdown and key hints.
- **Boot splash (`splash`):** The retro star in the middle of the theme's darkest shade, pulsing with a soft accent glow, and a row of loading squares that fill one by one while Linux starts (Plymouth; images from `python3 boot/splash.py`). If the system ever asks for a password at boot, it appears in a sticker pill.
- **Boot logo (`logo`):** Your mission badge instead of the Arch logo at the very start (only on systems whose kernel images show a logo).

To pick them by hand, list the ones you want:

```bash
retro-theme --boot grub,splash,logo    # all three
retro-theme --boot grub                # just the boot menu
```

`retro-theme --boot` on its own reuses the pieces you picked last time.

What each piece changes (made for GRUB + mkinitcpio unified kernel images):

- **grub:** sets `GRUB_THEME` and regenerates `grub.cfg`.
- **splash:** installs `plymouth` if needed, sets the `retro-orbit` Plymouth theme, adds `plymouth` after `udev` in `/etc/mkinitcpio.conf`, adds `quiet splash` to `/etc/kernel/cmdline` (and `splash` to `GRUB_CMDLINE_LINUX_DEFAULT`), and rebuilds the kernel images.
- **logo:** points the `--splash` image in `/etc/mkinitcpio.d/*.preset` at the badge and rebuilds the kernel images.
- Before anything changes, it backs up every file it touches to `/var/backups/retro-orbit-boot/`. It also keeps a copy of your current kernel image in `/boot/retro-orbit-backup/`, outside the folder GRUB scans for boot entries.
- If the kernel image rebuild fails, it puts your original settings back and rebuilds again.

`--boot` also sets up a small system service (`retro-orbit-boot.path`). When you switch themes, `retro-theme` writes just the theme's name to `/var/lib/retro-orbit/boot-request`. The service checks that name against its own root-owned copy of the themes in `/usr/local/share/retro-orbit`, then updates the GRUB menu and rebuilds the boot splash in the background, which takes about a minute. No password is stored and no sudo rule is added; the service only ever accepts a known theme name. After updating Retro Orbit, run `retro-theme --boot` once so the service gets the new artwork. `retro-theme --restore-boot` puts everything back.

### Notifications and apps

- **Notifications (swaync):** Notifications are sticker cards with a thick outline, a pill close button and pill action buttons. The notification center panel is framed like the bar, with pill quick-buttons, a pill "Clear" button and sticker media and slider cards. This follows every theme switch automatically.
- **GTK and Qt apps:** Run this once (it asks for your password):

  ```bash
  retro-theme --apps
  ```

  It installs `adw-gtk3` and writes the theme's colors for GTK 3 and GTK 4 apps (`~/.config/gtk-3.0/gtk.css`, `gtk-4.0/gtk.css`), so Thunar, pavucontrol, nwg-look and similar apps match. It also sets a qt5ct/qt6ct color scheme and sets `QT_QPA_PLATFORMTHEME=qt6ct` for Qt apps (`~/.config/hypr/generated/env.lua`); log out and back in once for that. After that, theme switches update the colors; reopen an app to see them.
- **Cursor:** Each theme has its own cursor set: a cream (theme-light) arrow with a dark outline, a hand, a text beam, resize arrows, a "not allowed" sign, a help cursor and an animated busy cursor where a planet orbits a ring. It follows every theme switch, and Hyprland, GTK, Qt and XWayland apps all use it.
- **Folder icons:** Retro folders in the theme's colors, with the stripe band and an emblem for Documents, Downloads, Music, Pictures, Videos, Home and Desktop. They sit on top of your existing icon theme, so all other icons stay the same.
- **Sounds:** Retro "mission control" beeps for volume changes, screenshots, errors and notifications, plus a short launch chime at login. They play from `~/.config/hypr/sounds/` (`bin/sound.sh`). Notifications beep through a swaync hook, which stays quiet for Do Not Disturb and for the volume and brightness pop-ups.
- **Undo:** `retro-theme --restore-apps` puts back the original notification style, GTK files, Qt settings, GTK theme, cursor, icons and sounds.

### Switching everything at once

To change the bar, Rofi, Kitty, wallpaper, logout screen, window borders and notification colors in one go, use either of these:

- **The ◐ button** at the right end of the bar opens a menu of the three themes.
- **A terminal:** run `retro-theme orbit`, `retro-theme expedition`, `retro-theme red-planet` or `retro-theme --list`.

Window borders come from `~/.config/hypr/generated/colors.lua`, which every switch rewrites, so they keep the theme's colors across config reloads and logins.

### Making your own theme

1. Copy a palette: `cp ~/.config/retro-orbit/themes/orbit.palette ~/.config/retro-orbit/themes/mine.palette`
2. Edit the colors, and set `FILE="Retro-Mine"`.
3. Add a 1920×1080 `mine.png` to `~/.config/retro-orbit/wallpapers/`.
4. Run `retro-theme mine`. It also appears in the ◐ menu.

### Undo

- **Restore your old desktop:** the installer backed up the Hyprland config (and kitty, swaync, shell rc files) it
  replaced to `~/.config/retro-orbit-backup-<date>/`. Copy `.config/hypr` from there back to `~/.config/hypr`.

### Drifting stars and docking animations

- **Drifting stars** (optional, off by default): the stars slowly drift behind the stripes.
  Turn it on from the ◐ menu (*Animate*) or with `retro-theme --live on`. On the retro design the same setting
  turns the ASCII planet instead (one full turn).
  It only plays while the charger is plugged in and stops by itself on battery.
  The loops are premade (`wallpapers/live/`, one per theme and design), so switching themes is instant.
  Needs `mpvpaper` (from the AUR: `yay -S mpvpaper`). Turn it off with `retro-theme --live off`.
- **Docking window animations**: windows glide up and settle into place, and drop away when closed.
  Undo with `retro-theme --restore-animations`.
- **Sound effects**: turn them on or off from the ◐ menu's *Sound effects* row, or with `retro-theme --sounds off` / `on`.
  Off silences the volume, screenshot, error and notification beeps, app event sounds and the login chime. Fuel alerts still play.
- **Solid windows**: every window is 100% opaque, focused or not, the terminal included.
  For slightly see-through unfocused windows, run `retro-theme --opacity default`; `retro-theme --opacity solid` turns it back on.

### Fuel alerts

Low-battery warnings with mission-control sounds: **Fuel at half** at 50% (a soft chirp), **Fuel low** at 20%, **Fuel critical** at 10%
(stays on screen until dismissed), and a **Docked** chime when you plug in the charger.
They always pop up on screen and play their sound, even in Do Not Disturb. Hear them all with `retro-theme --fuel test`; `retro-theme --fuel status` shows whether the watcher is running. Turn them off/on with `retro-theme --fuel off` / `--fuel on`.

### Spotify and Discord

- **Discord** (Vesktop or Vencord): the *Retro Orbit* theme is installed and switched on automatically, and follows
  every theme switch. If Discord was open during setup, turn it on once in Settings → Themes.
  Undo: `retro-theme --restore-discord` (bring it back: `retro-theme --discord`).
- **Setup does both for you.** The extras step installs Spotify with Spicetify, and Vesktop (Discord with Vencord built in), both themed right away.
  The official Discord app, if you have it, gets Vencord after you open it once and close it:
  a small watcher (started at login, `bin/app-mods.sh`) installs Spicetify's theme or Vencord right then and sends a notification.
  `~/.config/retro-orbit/bin/app-mods.sh status` shows what is still waiting; its log is `~/.config/retro-orbit/app-mods.log`.
- **Spotify** by hand (desktop app, via Spicetify): `curl -fsSL https://raw.githubusercontent.com/spicetify/cli/main/install.sh | sh`, open Spotify once, then run `retro-theme --spotify`.
  Theme switches recolor Spotify without restarting it: the new colors show up as soon as you click back into Spotify (nothing runs in the background). Undo: `retro-theme --restore-spotify`.

### orbit-fetch

[orbit-fetch](https://github.com/DamienR1/orbit-fetch) shows a pixel planet and your system info whenever a terminal opens.
Setup offers it (and installs fastfetch if needed); once installed, every setup run updates it too.
By hand: `curl -fsSL https://raw.githubusercontent.com/DamienR1/orbit-fetch/main/setup.sh | bash`.
Undo: `bash ~/.local/share/orbit-fetch-src/uninstall.sh`.

### Steam

The *Retro Orbit* Steam theme runs on [Millennium](https://steambrew.app), the Steam theme loader.

- **Look:** sticker-pill buttons and tabs, your selected game as an accent pill, a **LAUNCH** button,
  a band of the four stripe colors under each game's banner (the game art stays), and the downloads
  and achievement bars blend through the four stripe colors. Store and Community pages get a lighter touch.
- **Retro design (and Omarchy):** Steam and Spotify get a terminal look that matches Discord's system24 instead: square boxes named in their top border, DM Mono text and block progress bars.
- **Install:** setup offers it when Steam is installed. By hand:
  `retro-theme --millennium` (the upstream release, checksum-checked), then `retro-theme --steam`.
  Not the AUR `millennium-bin`: it lacks the loader for Steam's 64-bit client, so the theme never shows.
- **Theme switches** rewrite the Steam colors too; restart Steam to see them.
- If Steam was open when it was installed, turn it on once: Steam Settings → Millennium → Themes → *Retro Orbit*.
- **Undo:** close Steam, then `retro-theme --restore-steam` (bring it back: `retro-theme --steam`).
- Steam renames its internal style names now and then; if part of Steam stops matching after a Steam update,
  run the setup command again to pick up fixes.


### Wallpapers, colors and fonts

- **Wallpaper**: SUPER+SPACE → Appearance → Wallpaper… shows the theme's own wallpaper and every image in `~/Wallpapers` as a grid. The pick is kept per theme (`~/.config/retro-orbit/wallpaper-<theme>.png`) and pauses the animated wallpaper for that theme; pick **Theme's own** to go back. `retro-orbit theme wallpaper [pick|set <image>|reset|folder]`.
- **Colors from a wallpaper**: after picking a wallpaper, choose **Use colors from this wallpaper**, or run `retro-theme --from-wallpaper [image]`. It makes the **Custom** theme (in the theme picker like any other); cursor and icons come from the closest built-in theme. Boot screens keep the last built-in theme.
- **Font**: SUPER+SPACE → Appearance → Font… (or `retro-theme --font "Name Nerd Font"`) changes the bar, menus, notifications, lock screen, widgets and terminal font together.
- **Theme picker previews**: `retro-theme --previews on|off`.
- **Browsers**: `retro-theme --browsers` (once, asks for your password) to turn it on, `retro-theme --browsers off` to remove it.

### Control center, game mode and power

- **Control center**: click the Arch icon at the left of the bar, or SUPER+C. Wi-Fi, Bluetooth, Silence, Night light, Game mode and Stay awake tiles, volume and brightness sliders, power profile, and shortcuts (menu, theme, wallpaper, overview, lock, power). Right-click the icon for the app launcher.
- **Workspace overview**: SUPER+A shows every workspace with live window previews; click one to go there.
- **Game mode** (the controller button on the bar): turns off animations, blur, shadows, the animated wallpaper and the widgets, and switches to the performance power profile; click again to put everything back.
- **Power profile**: in the control center, or right-click the game mode button for a menu. `retro-orbit power [saver|balanced|performance|next]`.

### Backup, restore and uninstall

- `retro-orbit backup [file]` saves your choices (theme, design, font, bar layout, widgets and their layout, wallpapers, toggles, weather location, calendar link, web apps, `user.lua` / `monitors.lua`) to `~/retro-orbit-<date>.tar.gz`, readable by you only (it holds the calendar link).
- `retro-orbit restore [file]` puts them back, on this PC or after a fresh install on another.
- `retro-orbit uninstall` takes a backup first, then puts back the app themes, login and boot screens and the configs from before Retro Orbit, removes its services, links and browser policy, and moves `~/.config/retro-orbit` aside (nothing is deleted).

### Menu, updates and daily tools

SUPER+SPACE opens the Retro Orbit menu (Apps, Appearance, Toggles, Capture, Tools, Install, Remove, Update, Setup, System); every menu entry is also a terminal command, `retro-orbit <group> <command>`, and `retro-orbit` alone lists them.

| Keys / command | Does |
|---|---|
| SUPER + SPACE | The Retro Orbit menu |
| `retro-orbit update` (menu → Update) | Snapshot, update Retro Orbit and run its migrations, then all system and AUR packages |
| `retro-orbit app install` / `remove` | Install or remove the optional apps and AI tools from the installer's lists |
| `retro-orbit app web` | Add a web app: a site in its own window, in the app launcher |
| SUPER + ALT + O | Copy the text in a screen area (OCR) |
| SUPER + CTRL + ALT + Print | Record an area of the screen; press again to stop (saved in ~/Videos/Recordings) |
| SUPER + CTRL + R | Set a reminder (`retro-orbit reminder 10 "Tea"`) |
| SUPER + ALT + N | Time, date, battery and weather as a notification |
| `retro-orbit toggle` | Night light, do not disturb, stay awake, bar auto-hide, sounds, widgets, animated wallpaper, screensaver |

After 5 idle minutes the ASCII planet screensaver starts (any key or mouse move closes it); the screen locks at 10 minutes.

## Troubleshooting

| Problem | Fix |
|---|---|
| Login screen background stopped following theme switches | Something replaced the theme's settings link. Run `retro-theme --login` once. |
| `retro-theme: command not found` | Open a new terminal (the installer adds `~/.local/bin` to your PATH). |
| Window borders have the wrong color | Run `retro-theme --reapply`. |
| Screen is zoomed / wrong resolution | Set your monitor in `~/.config/hypr/monitors.lua` (or arrange it with `nwg-displays` and copy the result there). |
| Boot splash doesn't show | Run `retro-theme --boot` again. Make sure only one `arch-linux*.efi` is in `/boot/EFI/Linux`. |
| Drifting stars don't move | They only play on the charger. Check with `retro-theme --live status`; the first loop takes a minute or two to build. Needs `mpvpaper` (`yay -S mpvpaper`). |
| `spicetify-cli` fails to build from the AUR | Use Spicetify's own installer: `curl -fsSL https://raw.githubusercontent.com/spicetify/cli/main/install.sh \| sh`, then `retro-theme --spotify`. |
| Discord isn't themed | Needs Vencord or Vesktop. Quit Discord fully, run `retro-theme --discord`, reopen, and check Settings → Themes → **Retro Orbit** is on. |
| Discord text is hard to read / colors look wrong | Set Discord Settings → Appearance to plain **Dark** (not a Nitro color theme), then `retro-theme --discord` and Ctrl+R in Discord. |
| Something else looks off | Run `retro-theme --reapply`. Every file the installer changed is backed up in `~/.config/retro-orbit-backup-<date>/`. |

## Credits

- Login screen: JaKooLit's [simple-sddm-2](https://github.com/JaKooLit/simple-sddm-2) theme, restyled by `retro-theme --login`.
- Earlier versions were built on [KoolDots](https://github.com/LinuxBeginnings/Hyprland-Dots) by JaKooLit and LinuxBeginnings.
- Tested on Hyprland 0.57 (Lua config).

## Homarr dashboard

`extras/homarr/` has a Retro Orbit stylesheet for each theme (sticker cards, cream top bar, wallpaper stripes).
Copy the one you want and paste it into Homarr: **Board → Settings → Custom CSS**. Then upload the matching
`homarr-<theme>.jpg` as the board background (stripes along the bottom, an MK / CLUSTER badge in the corner). Homarr runs on its own server,
so it doesn't follow the theme switcher — paste a different file to change it. They're also regenerated on your
computer in `~/.config/retro-orbit/homarr/` whenever you edit `templates/homarr.css`.

### System snapshots

`retro-theme --snapshots` installs snapper, snap-pac and grub-btrfs. Every pacman install or update then takes a
snapshot before and after, the last 10 are kept, and GRUB gets an **Arch Linux snapshots** submenu. It needs a btrfs
root mounted from a subvolume (the `archinstall` btrfs layout: `@`, `@home`, …). Snapshots go in a top-level
`@snapshots` subvolume, mounted at `/.snapshots`. Only `@` is snapshotted: `/home`, logs and the package cache are never rolled back.

- List snapshots: `sudo snapper -c root list`
- Undo the file changes between two snapshots on the running system: `sudo snapper -c root undochange 12..13`
- An update broke booting: in GRUB pick **Arch Linux snapshots** and the snapshot from before the update. It starts
  with a temporary writable layer. To keep that system for good, swap it in as `@`:

  ```bash
  sudo mount -o subvolid=5 /dev/<your-root-partition> /mnt
  sudo mv /mnt/@ /mnt/@broken
  sudo btrfs subvolume snapshot /mnt/@snapshots/<N>/snapshot /mnt/@
  sudo umount /mnt && reboot
  ```

  Delete `@broken` once everything works (`sudo btrfs subvolume delete`). Don't use `snapper rollback`: the
  fstab mounts `@` by name, so it has no effect.

Kernels live on the separate `/boot` partition and are **not** in snapshots. If you go back past a kernel update,
run `sudo pacman -S linux` afterwards so the kernel matches the restored system. With the Retro Orbit boot splash
(kernel images in `/boot/EFI/Linux`), setup also builds a plain `/boot/initramfs-linux.img`, because that's what the
snapshot menu boots. Snapshots sit on the same disk as your system: they protect against bad updates, not a dead disk.
