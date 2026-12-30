local constants = {}

constants.builtin_sensors = {
  { name = "research", enabled = true, order = "ba" },
  { name = "position", enabled = false, order = "bb" },
  { name = "evolution", enabled = true, order = "bc" },
  { name = "pollution", enabled = false, order = "bd" },
  { name = "playtime", enabled = true, order = "be" },
  { name = "daytime", enabled = true, order = "bf" },
}

-- Vanilla sprites, by the locale key of the stat name
constants.icons = {
  ["statsgui.research-finished"] = "virtual-signal/signal-science-pack",
  ["statsgui.position"] = "virtual-signal/signal-map-marker",
  ["statsgui.evolution"] = "entity/small-biter",
  ["statsgui.pollution"] = "airborne-pollutant/pollution",
  ["statsgui.playtime"] = "virtual-signal/signal-hourglass",
  ["statsgui.time"] = "virtual-signal/signal-sun",
}

-- Same height as mod-gui buttons
constants.cell_height = 40

-- Unscaled dimensions of the vanilla interface, used when the position is set to right
-- Width of the panel with the minimap: `8 + right_menu_width + 8` in core/prototypes/style.lua
constants.side_panel_width = 256
-- The FPS/UPS indicator and the clock are lines of text below each other
constants.indicator_margin = 20
constants.indicator_line_height = 20
constants.remote_view_top = 40
constants.remote_view_border = 12

constants.interface_version = 1

constants.research_progress_samples_count = 3

return constants
