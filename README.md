# Retro Orbit — a space-age theme for JaKooLit's Arch-Hyprland

There are three looks, and you can switch between them at any time:

| Theme | Look |
|---|---|
| `orbit` | Navy, cream, orange and mustard, with a striped sun and a ringed planet (the default) |
| `expedition` | Royal blue with red, orange and mustard sunset stripes and a mustard Saturn |
| `red-planet` | Dark navy and Mars red, with a big banded planet and a rocket on its trajectory |

Each theme recolors Waybar, Rofi, Kitty, the Hyprland window borders and Fastfetch, and switches the wallpaper.

## Install

Install JaKooLit's Arch-Hyprland first. Then run this one command:

```bash
curl -fsSL https://raw.githubusercontent.com/YOUR-GITHUB-NAME/retro-orbit/main/setup.sh | bash
```

To start on a specific theme, add its name:

```bash
curl -fsSL https://raw.githubusercontent.com/YOUR-GITHUB-NAME/retro-orbit/main/setup.sh | bash -s -- red-planet
```

Run the same command again later to update. It pulls the latest version and keeps your current theme.

Without the internet, unzip the folder and run `./install.sh` instead.

The script backs up every file it changes to `~/.config/retro-orbit-backup-<date>/`.

## Switching themes

Any of these work:

- **SUPER + CTRL + ALT + T** opens a Rofi menu of the themes.
- **The ◐ button** on the right side of the bar opens the same menu.
- **From a terminal:** run `retro-theme expedition`, `retro-theme red-planet`, `retro-theme orbit` or `retro-theme --list`.

The switch applies right away: the wallpaper changes, the bar restarts, borders recolor and open Kitty windows update.

## Making your own theme

1. Copy a palette: `cp ~/.config/retro-orbit/themes/orbit.palette ~/.config/retro-orbit/themes/mine.palette`
2. Edit the hex colors (each one is commented by role).
3. Add a 1920×1080 `mine.png` to `~/.config/retro-orbit/wallpapers/`.
4. Run `retro-theme mine`.

To change the layout or styling for every theme at once, edit the files in `~/.config/retro-orbit/templates/`. Don't edit the generated files in waybar/, rofi/, etc., because they get overwritten on every switch.

## Notes

- **Wallust:** If you pick a wallpaper with SUPER+W, wallust may recolor some apps. Run `retro-theme --reapply` to put the theme back.
- **Undo:** Copy the files back from the backup folder. Then delete the "Retro Orbit" lines at the end of `hyprland.conf`, `kitty.conf` and `rofi/config.rasi`.
- **Font:** JetBrainsMono Nerd Font, which JaKooLit installs.
- **Other screen sizes:** The SVG source for each wallpaper is in `wallpapers/`. To export a different size, run `rsvg-convert -w 1366 -h 768 red-planet.svg -o red-planet.png`.
