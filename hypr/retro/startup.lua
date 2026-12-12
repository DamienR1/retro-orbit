-- Retro Orbit — programs started once per Hyprland session.
local BIN = "$HOME/.config/retro-orbit/bin"

hl.on("hyprland.start", function()
  hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
  hl.exec_cmd("systemctl --user start hyprpolkitagent")
  hl.exec_cmd("swaync")
  hl.exec_cmd("hypridle")
  hl.exec_cmd("wl-paste --type text --watch cliphist store")
  hl.exec_cmd("wl-paste --type image --watch cliphist store")
  hl.exec_cmd("nm-applet --indicator")
  -- wallpaper daemon, bar, theme colors, and the optional Retro Orbit daemons (widgets, fuel alerts, …)
  hl.exec_cmd(BIN .. "/session-start.sh")
end)
