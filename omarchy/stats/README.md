# Retro Orbit stats for the Omarchy bar

![Network, disk, CPU, memory and temperature in the bar](preview.png)

Small system readouts for the bar: network speed, CPU, memory, disk and temperature. Click one for btop.
Each widget shows one readout, so you can spread them over the bar.

## Install

```bash
omarchy plugin add https://github.com/DamienR1/omarchy-orbit-stats --enable --yes
omarchy bar set orbit.stats stat cpu
```

`stat` is `net`, `cpu`, `mem`, `disk` or `temp`. For more than one readout, add more entries to a section of
`bar.layout` in `~/.config/omarchy/shell.json`:

```json
{ "id": "orbit.stats", "stat": "cpu" },
{ "id": "orbit.stats", "stat": "mem" }
```

Needs Omarchy 4.6 and nothing else. It works in Omarchy's own bar and in the
[Retro Orbit bar](https://github.com/DamienR1/omarchy-orbit-bar).

## Remove

```bash
omarchy plugin remove orbit.stats
```

Part of [Retro Orbit](https://github.com/DamienR1/retro-orbit), which also has nine matching themes, cursors and
an installer for everything at once. This repo is exported from there, so please open issues and changes there.
