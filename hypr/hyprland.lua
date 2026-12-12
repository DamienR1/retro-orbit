-- Retro Orbit — Hyprland config (Lua). Installed by install.sh; an update overwrites this file
-- and everything in retro/. Your own changes go in user.lua and monitors.lua (never overwritten).
local hypr = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr"

local function load(path, required)
  local f = io.open(hypr .. "/" .. path, "r")
  if not f then
    if required then print("[retro-orbit] missing " .. path) end
    return
  end
  f:close()
  local ok, err = pcall(dofile, hypr .. "/" .. path)
  if not ok then print("[retro-orbit] " .. path .. ": " .. tostring(err)) end
end

load("retro/settings.lua", true)
load("retro/rules.lua", true)
load("retro/keybinds.lua", true)
load("retro/startup.lua", true)
-- written by retro-theme: theme colors, animation preset, solid windows, Qt env
load("generated/colors.lua")
load("generated/animations.lua")
load("generated/opacity.lua")
load("generated/env.lua")
load("monitors.lua")
load("user.lua")
