-- Retro Orbit — window and layer rules.

local function float(name, class, title)
  local match = {}
  if class then match.class = class end
  if title then match.title = title end
  hl.window_rule({ name = name, match = match, float = true, center = true })
end

float("float-pavucontrol", "^(org.pulseaudio.pavucontrol|pavucontrol)$")
float("float-blueman", "^(blueman-manager)$")
float("float-nm", "^(nm-connection-editor)$")
float("float-polkit", "^(polkit-gnome-authentication-agent-1|hyprpolkitagent|org.kde.polkit-kde-authentication-agent-1)$")
float("float-portal", "^(xdg-desktop-portal-gtk|xdg-desktop-portal-hyprland)$")
float("float-nwg-look", "^(nwg-look|qt5ct|qt6ct)$")
float("float-file-dialog", nil, "^(Open File|Save File|Save As|Open Folder|Select a File|Choose Files)(.*)$")
hl.window_rule({ name = "pip", match = { title = "^(Picture-in-Picture)$" }, float = true, pin = true, keep_aspect_ratio = true })
hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({
  name = "fix-xwayland-drags",
  match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
  no_focus = true,
})

for _, ns in ipairs({ "rofi", "swaync-control-center", "swaync-notification-window", "logout_dialog" }) do
  hl.layer_rule({ name = "blur-" .. ns, match = { namespace = "^(" .. ns .. ")$" }, blur = true, ignore_alpha = 0.5 })
end
hl.layer_rule({ name = "blur-waybar", match = { namespace = "^(waybar)$" }, blur = true, ignore_alpha = 0.5 })
