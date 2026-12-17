# Retro Orbit bar for Omarchy

![The Retro Orbit bar in its five looks](preview.png)

The Omarchy bar with five space-age looks: **sticker**, **islands**, **patches**, **btop** and **panels**.
It is a fork of Omarchy's own bar, so your widgets, layout and bar position keep working.

## Install

```bash
omarchy plugin add https://github.com/DamienR1/omarchy-orbit-bar --yes
~/.config/omarchy/plugins/orbit.bar/orbit-bar sticker
```

The second command picks a look and makes this your bar. It restarts the Omarchy shell once.

## Use

```bash
~/.config/omarchy/plugins/orbit.bar/orbit-bar next      # the next look
~/.config/omarchy/plugins/orbit.bar/orbit-bar btop      # one by name
~/.config/omarchy/plugins/orbit.bar/orbit-bar omarchy   # this bar, drawn like Omarchy's own
```

Looks change live. Colors follow your theme; the `retro-*` themes from Retro Orbit have their own bar colors.
A key for it, in `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + ALT + B", "Next bar look", os.getenv("HOME") .. "/.config/omarchy/plugins/orbit.bar/orbit-bar next")
```

Needs Omarchy 4.6 and nothing else.

## Remove

```bash
omarchy bar reset
omarchy plugin remove orbit.bar
rm -f ~/.config/omarchy/orbit-bar-style
```

Part of [Retro Orbit](https://github.com/DamienR1/retro-orbit), which also has nine matching themes, cursors and
an installer for everything at once. This repo is exported from there, so please open issues and changes there.
