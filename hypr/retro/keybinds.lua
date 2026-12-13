-- Retro Orbit — keybinds. Same keys KoolDots used, so muscle memory carries over.
-- Add your own in ~/.config/hypr/user.lua.
local RO = "$HOME/.config/retro-orbit"
local BIN = RO .. "/bin"
local terminal = "kitty"
local files = "thunar"
local exec = hl.dsp.exec_cmd

local function bind(keys, action, desc, opts)  -- desc: shown by SUPER+H
  local o = { description = desc }
  for k, v in pairs(opts or {}) do o[k] = v end   -- a copy: some option tables are shared between binds
  hl.bind(keys, action, o)
end

-- apps and menus
bind("SUPER + Return", exec(terminal), "Terminal")
bind("SUPER + E", exec(files), "File manager")
bind("SUPER + D", exec(RO .. "/launcher.sh"), "App launcher")
bind("SUPER + ALT + B", exec(RO .. "/retro-theme.sh --layout"), "Bar layout")
bind("SUPER + ALT + V", exec(RO .. "/clipboard.sh"), "Clipboard history")
bind("SUPER + M", exec("qs -p " .. RO .. "/widgets ipc call widgets toggle >/dev/null 2>&1"), "Show / hide desktop widgets")
bind("SUPER + SHIFT + N", exec("swaync-client -t -sw"), "Notification center")
bind("SUPER + N", exec(BIN .. "/nightlight.sh toggle"), "Night light on / off")
bind("SUPER + ALT + R", exec(BIN .. "/refresh.sh"), "Restart the bar and notifications")
bind("SUPER + CTRL + ALT + B", exec("pkill -SIGUSR1 waybar"), "Show / hide the bar")
bind("SUPER + H", exec(BIN .. "/keyhints.sh"), "This list of keybinds")

-- session
bind("CTRL + ALT + L", exec(BIN .. "/retro-orbit system lock"), "Lock the screen")
bind("CTRL + ALT + P", exec(BIN .. "/power-menu.sh"), "Power menu (lock, log out, reboot, power off)")
bind("CTRL + ALT + Delete", exec("hyprctl dispatch 'hl.dsp.exit()'"), "Log out (quit Hyprland)")

-- windows
bind("SUPER + Q", hl.dsp.window.close(), "Close the window")
bind("SUPER + SPACE", exec(BIN .. "/menu.sh"), "Retro Orbit menu")
bind("SUPER + C", exec(BIN .. "/control-center.sh toggle"), "Control center")
bind("SUPER + A", exec(BIN .. "/control-center.sh overview"), "Workspace overview")
bind("SUPER + SHIFT + SPACE", hl.dsp.window.float({ action = "toggle" }), "Float / tile the window")
bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "maximized" }), "Maximize the window")
bind("SUPER + SHIFT + F", hl.dsp.window.fullscreen(), "Fullscreen")
bind("SUPER + P", hl.dsp.window.pseudo(), "Pseudo-tile the window")
bind("SUPER + SHIFT + I", hl.dsp.layout("togglesplit"), "Split direction")
bind("SUPER + G", hl.dsp.group.toggle(), "Group windows into tabs / ungroup")
bind("SUPER + Tab", hl.dsp.group.next(), "Next window in the group")
bind("ALT + Tab", hl.dsp.window.cycle_next(), "Next window")
for _, d in ipairs({ "left", "right", "up", "down" }) do
  bind("SUPER + " .. d, hl.dsp.focus({ direction = d }), "Focus the window " .. d)
  bind("SUPER + CTRL + " .. d, hl.dsp.window.move({ direction = d }), "Move the window " .. d)
  bind("SUPER + ALT + " .. d, hl.dsp.window.swap({ direction = d }), "Swap with the window " .. d)
end
bind("SUPER + SHIFT + left", hl.dsp.window.resize({ x = -50, y = 0, relative = true }), "Make the window narrower", { repeating = true })
bind("SUPER + SHIFT + right", hl.dsp.window.resize({ x = 50, y = 0, relative = true }), "Make the window wider", { repeating = true })
bind("SUPER + SHIFT + up", hl.dsp.window.resize({ x = 0, y = -50, relative = true }), "Make the window shorter", { repeating = true })
bind("SUPER + SHIFT + down", hl.dsp.window.resize({ x = 0, y = 50, relative = true }), "Make the window taller", { repeating = true })
bind("SUPER + mouse:272", hl.dsp.window.drag(), "Drag to move the window", { mouse = true })
bind("SUPER + mouse:273", hl.dsp.window.resize(), "Drag to resize the window", { mouse = true })

-- workspaces
for i = 1, 10 do
  local key = i % 10
  bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }), "Go to workspace " .. i)
  bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), "Move the window to workspace " .. i)
end
bind("SUPER + U", hl.dsp.workspace.toggle_special("magic"), "Show / hide the scratchpad workspace")
bind("SUPER + SHIFT + U", hl.dsp.window.move({ workspace = "special:magic" }), "Move the window to the scratchpad")
bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "e+1" }), "Next workspace")
bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "e-1" }), "Previous workspace")
bind("SUPER + period", hl.dsp.focus({ workspace = "e+1" }), "Next workspace")
bind("SUPER + comma", hl.dsp.focus({ workspace = "e-1" }), "Previous workspace")

-- screenshots
bind("SUPER + Print", exec(BIN .. "/screenshot.sh now"), "Screenshot: whole screen")
bind("SUPER + SHIFT + Print", exec(BIN .. "/screenshot.sh area"), "Screenshot: area")
bind("ALT + Print", exec(BIN .. "/screenshot.sh window"), "Screenshot: window")
bind("SUPER + CTRL + Print", exec(BIN .. "/screenshot.sh in5"), "Screenshot: whole screen in 5 s")
bind("SUPER + SHIFT + S", exec(BIN .. "/screenshot.sh area"), "Screenshot: area")
-- daily tools (bin/tools.sh)
bind("SUPER + ALT + O", exec(BIN .. "/tools.sh ocr"), "Copy the text in a screen area (OCR)")
bind("SUPER + CTRL + ALT + Print", exec(BIN .. "/tools.sh record area"), "Record an area of the screen (again: stop)")
bind("SUPER + CTRL + R", exec(BIN .. "/tools.sh reminder"), "Set a reminder")
bind("SUPER + ALT + N", exec(BIN .. "/tools.sh notice"), "Time, battery and weather")

-- media keys (work on the lock screen too)
local locked = { locked = true, repeating = true }
bind("XF86AudioRaiseVolume", exec(BIN .. "/osd.sh volume up"), "Volume up", locked)
bind("XF86AudioLowerVolume", exec(BIN .. "/osd.sh volume down"), "Volume down", locked)
bind("XF86AudioMute", exec(BIN .. "/osd.sh volume mute"), "Mute", { locked = true })
bind("XF86AudioMicMute", exec(BIN .. "/osd.sh mic mute"), "Mute the microphone", { locked = true })
bind("XF86MonBrightnessUp", exec(BIN .. "/osd.sh brightness up"), "Brightness up", locked)
bind("XF86MonBrightnessDown", exec(BIN .. "/osd.sh brightness down"), "Brightness down", locked)
bind("XF86AudioPlay", exec("playerctl play-pause"), "Play / pause", { locked = true })
bind("XF86AudioPause", exec("playerctl play-pause"), "Play / pause", { locked = true })
bind("XF86AudioNext", exec("playerctl next"), "Next track", { locked = true })
bind("XF86AudioPrev", exec("playerctl previous"), "Previous track", { locked = true })
bind("XF86Sleep", exec("systemctl suspend"), "Sleep", { locked = true })
