-- Retro Orbit — keybinds. Same keys KoolDots used, so muscle memory carries over.
-- Add your own in ~/.config/hypr/user.lua.
local RO = "$HOME/.config/retro-orbit"
local BIN = RO .. "/bin"
local terminal = "kitty"
local files = "thunar"
local exec = hl.dsp.exec_cmd

local function bind(keys, action, opts)
  if opts then hl.bind(keys, action, opts) else hl.bind(keys, action) end
end

-- apps and menus
bind("SUPER + Return", exec(terminal))
bind("SUPER + E", exec(files))
bind("SUPER + D", exec(RO .. "/launcher.sh"))
bind("SUPER + W", exec(RO .. "/retro-theme.sh"))
bind("SUPER + ALT + B", exec(RO .. "/retro-theme.sh --layout"))
bind("SUPER + ALT + V", exec(RO .. "/clipboard.sh"))
bind("SUPER + M", exec("qs -p " .. RO .. "/widgets ipc call widgets toggle >/dev/null 2>&1"))
bind("SUPER + SHIFT + N", exec("swaync-client -t -sw"))
bind("SUPER + N", exec(BIN .. "/nightlight.sh toggle"))
bind("SUPER + ALT + R", exec(BIN .. "/refresh.sh"))
bind("SUPER + CTRL + ALT + B", exec("pkill -SIGUSR1 waybar"))
bind("SUPER + H", exec(BIN .. "/keyhints.sh"))

-- session
bind("CTRL + ALT + L", exec(BIN .. "/retro-orbit system lock"))
bind("CTRL + ALT + P", exec(BIN .. "/power-menu.sh"))
bind("CTRL + ALT + Delete", exec("hyprctl dispatch 'hl.dsp.exit()'"))

-- windows
bind("SUPER + Q", hl.dsp.window.close())
bind("SUPER + SPACE", exec(BIN .. "/menu.sh"))
bind("SUPER + SHIFT + SPACE", hl.dsp.window.float({ action = "toggle" }))
bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
bind("SUPER + SHIFT + F", hl.dsp.window.fullscreen())
bind("SUPER + P", hl.dsp.window.pseudo())
bind("SUPER + SHIFT + I", hl.dsp.layout("togglesplit"))
bind("SUPER + G", hl.dsp.group.toggle())
bind("SUPER + Tab", hl.dsp.group.next())
bind("ALT + Tab", hl.dsp.window.cycle_next())
for _, d in ipairs({ "left", "right", "up", "down" }) do
  bind("SUPER + " .. d, hl.dsp.focus({ direction = d }))
  bind("SUPER + CTRL + " .. d, hl.dsp.window.move({ direction = d }))
  bind("SUPER + ALT + " .. d, hl.dsp.window.swap({ direction = d }))
end
bind("SUPER + SHIFT + left", hl.dsp.window.resize({ x = -50, y = 0, relative = true }), { repeating = true })
bind("SUPER + SHIFT + right", hl.dsp.window.resize({ x = 50, y = 0, relative = true }), { repeating = true })
bind("SUPER + SHIFT + up", hl.dsp.window.resize({ x = 0, y = -50, relative = true }), { repeating = true })
bind("SUPER + SHIFT + down", hl.dsp.window.resize({ x = 0, y = 50, relative = true }), { repeating = true })
bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- workspaces
for i = 1, 10 do
  local key = i % 10
  bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }))
  bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
bind("SUPER + U", hl.dsp.workspace.toggle_special("magic"))
bind("SUPER + SHIFT + U", hl.dsp.window.move({ workspace = "special:magic" }))
bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
bind("SUPER + period", hl.dsp.focus({ workspace = "e+1" }))
bind("SUPER + comma", hl.dsp.focus({ workspace = "e-1" }))

-- screenshots
bind("SUPER + Print", exec(BIN .. "/screenshot.sh now"))
bind("SUPER + SHIFT + Print", exec(BIN .. "/screenshot.sh area"))
bind("ALT + Print", exec(BIN .. "/screenshot.sh window"))
bind("SUPER + CTRL + Print", exec(BIN .. "/screenshot.sh in5"))
bind("SUPER + SHIFT + S", exec(BIN .. "/screenshot.sh area"))
-- daily tools (bin/tools.sh)
bind("SUPER + ALT + O", exec(BIN .. "/tools.sh ocr"))
bind("SUPER + CTRL + ALT + Print", exec(BIN .. "/tools.sh record area"))
bind("SUPER + CTRL + R", exec(BIN .. "/tools.sh reminder"))
bind("SUPER + ALT + N", exec(BIN .. "/tools.sh notice"))

-- media keys (work on the lock screen too)
local locked = { locked = true, repeating = true }
bind("XF86AudioRaiseVolume", exec(BIN .. "/osd.sh volume up"), locked)
bind("XF86AudioLowerVolume", exec(BIN .. "/osd.sh volume down"), locked)
bind("XF86AudioMute", exec(BIN .. "/osd.sh volume mute"), { locked = true })
bind("XF86AudioMicMute", exec(BIN .. "/osd.sh mic mute"), { locked = true })
bind("XF86MonBrightnessUp", exec(BIN .. "/osd.sh brightness up"), locked)
bind("XF86MonBrightnessDown", exec(BIN .. "/osd.sh brightness down"), locked)
bind("XF86AudioPlay", exec("playerctl play-pause"), { locked = true })
bind("XF86AudioPause", exec("playerctl play-pause"), { locked = true })
bind("XF86AudioNext", exec("playerctl next"), { locked = true })
bind("XF86AudioPrev", exec("playerctl previous"), { locked = true })
bind("XF86Sleep", exec("systemctl suspend"), { locked = true })
