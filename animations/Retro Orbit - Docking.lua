-- Retro Orbit - Docking
-- Windows glide up into place and settle with a small overshoot, like a capsule
-- docking; closing undocks them with a quick drop and fade. Workspaces slide sideways.

hl.config({
  animations = {
    enabled = true,
  },
})

hl.curve("dock", { type = "bezier", points = { { 0.16, 1.12 }, { 0.3, 1.0 } } })
hl.curve("undock", { type = "bezier", points = { { 0.55, 0.0 }, { 0.85, 0.35 } } })
hl.curve("glide", { type = "bezier", points = { { 0.22, 1.0 }, { 0.36, 1.0 } } })
hl.curve("liner", { type = "bezier", points = { { 1, 1 }, { 1, 1 } } })

hl.animation({ leaf = "windows", enabled = true, speed = 4, bezier = "dock", style = "slide" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, bezier = "dock", style = "slide bottom" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2.5, bezier = "undock", style = "slide bottom" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, bezier = "dock", style = "slide" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 3, bezier = "glide" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 2.5, bezier = "undock" })
hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "glide" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 3, bezier = "dock", style = "popin 90%" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 2, bezier = "undock", style = "fade" })
hl.animation({ leaf = "border", enabled = true, speed = 2, bezier = "liner" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "glide", style = "slidefade 12%" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4, bezier = "dock", style = "slidevert" })
