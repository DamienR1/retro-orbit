# Retro Orbit desktop widgets for Omarchy

![The desktop cards on an empty workspace](preview.png)

Cards on your desktop while the workspace is empty: mission clock, weather, calendar, system telemetry, Proxmox,
Home Assistant, Hermes Agent and a live ISS tracker. They take their colors from your theme.

## Install

```bash
omarchy plugin add https://github.com/DamienR1/omarchy-orbit-widgets --enable --yes
```

## Set up

Weather uses Omarchy's own weather location. Cards that need an account stay empty or hidden until you connect
them. Where a card says "menu → Setup → Retro Orbit" (that menu comes with the full Retro Orbit), run the command here:

```bash
cd ~/.config/omarchy/plugins/orbit.widgets
./orbit-setup location   # city for the weather and ISS cards
./orbit-setup calendar   # your private iCal link
./orbit-setup proxmox    # a Proxmox node, over ssh
./orbit-setup home       # Home Assistant address, token and devices
```

Your settings are saved in `~/.config/retro-orbit`, the Home Assistant token and calendar link readable by you only.

- Move and resize: `omarchy-shell orbit-widgets toggle`, then left-drag or right-drag. Run it again to finish.
- Hide a card: put its name on a line of `~/.config/retro-orbit/widgets-hidden`
  (`clock`, `weather`, `calendar`, `telemetry`, `proxmox`, `hermes`, `home`, `orbit`).
  Until that file exists, only `hermes` is hidden.

The plugin also plays a short beep for notifications, except in Do Not Disturb.
Turn that off with `touch ~/.config/retro-orbit/.sounds-off`.

## What it connects to

Open-Meteo (weather, city search), wheretheiss.at (ISS), and only what you set up yourself: your calendar link,
your Proxmox node and your Home Assistant. Needs Omarchy 4.6 and Python, which Omarchy includes.

## Remove

```bash
omarchy plugin remove orbit.widgets
rm -r ~/.config/retro-orbit   # your settings, including the token and calendar link
```

Part of [Retro Orbit](https://github.com/DamienR1/retro-orbit), which also has nine matching themes, cursors and
an installer for everything at once. This repo is exported from there, so please open issues and changes there.
