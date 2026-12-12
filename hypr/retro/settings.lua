-- Retro Orbit — core Hyprland settings. Colors come from generated/colors.lua (retro-theme).

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
-- NVIDIA driver loaded (setup installs it when it finds an NVIDIA GPU): video decode and GL through it
local nv = io.open("/proc/driver/nvidia/version")
if nv then
  nv:close()
  hl.env("LIBVA_DRIVER_NAME", "nvidia")
  hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
  hl.env("NVD_BACKEND", "direct")
end
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("SDL_VIDEODRIVER", "wayland,x11")
hl.env("CLUTTER_BACKEND", "wayland")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

hl.config({
  general = {
    gaps_in = 4,
    gaps_out = 10,
    border_size = 2,
    col = { active_border = "rgb(E8742C)", inactive_border = "rgb(1B2E4B)" },
    resize_on_border = true,
    layout = "dwindle",
  },
  decoration = {
    rounding = 0,
    active_opacity = 1.0,
    inactive_opacity = 0.95,
    shadow = { enabled = true, range = 6, render_power = 3, color = 0xee000000 },
    blur = { enabled = true, size = 4, passes = 2, new_optimizations = true },
  },
  animations = { enabled = true },
  dwindle = { preserve_split = true },
  master = { new_status = "master" },
  input = {
    kb_layout = "us",
    follow_mouse = 1,
    numlock_by_default = true,
    repeat_rate = 50,
    repeat_delay = 300,
    sensitivity = 0,
    touchpad = { natural_scroll = true, disable_while_typing = true, tap_to_click = true },
  },
  misc = {
    force_default_wallpaper = 0,
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    mouse_move_enables_dpms = true,
    key_press_enables_dpms = true,
    focus_on_activate = true,
  },
  cursor = { no_hardware_cursors = false },
  xwayland = { force_zero_scaling = true },
})

-- default animations; generated/animations.lua (Retro Orbit docking preset) replaces these
hl.curve("glide", { type = "bezier", points = { { 0.22, 1.0 }, { 0.36, 1.0 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.animation({ leaf = "global", enabled = true, speed = 8, bezier = "default" })
hl.animation({ leaf = "windows", enabled = true, speed = 4, bezier = "glide", style = "popin 85%" })
hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "glide" })
hl.animation({ leaf = "border", enabled = true, speed = 4, bezier = "linear" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "glide", style = "slide" })

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
