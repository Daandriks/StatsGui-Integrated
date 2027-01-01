local player_data = {}

local groups = require("groups")

function player_data.init(player_index)
  storage.players[player_index] = {
    settings = {},
    networks = {},
  }
end

--- Carries the "single line" setting of the original mod over to the layout setting.
--- Only for existing saves: changes made by a mod are not stored outside of the save, so doing this in new games would
--- override the chosen layout every time.
function player_data.migrate_single_line(player)
  local mod_settings = player.mod_settings
  if not mod_settings["statsgui-single-line"].value then
    mod_settings["statsgui-single-line"] = { value = true }
    mod_settings["statsgui-layout"] = { value = "vertical" }
  end
end

--- Removes the panel of 1.0.0, which the panels replace.
function player_data.migrate_stats_window(player_table)
  local window = player_table.stats_window
  if window and window.valid then
    local parent = window.parent
    window.destroy()
    -- Do not leave an empty mod-gui bar behind
    if parent.name == "mod_gui_inner_frame" and #parent.children == 0 then
      parent.parent.destroy()
    end
  end
  player_table.stats_window = nil
  player_table.visible_sensors = nil
  player_table.networks = player_table.networks or {}
end

function player_data.update_settings(player, player_table)
  local mod_settings = player.mod_settings
  local settings = {
    adjust_for_clock = mod_settings["statsgui-adjust-for-clock"].value,
    adjust_for_ups = mod_settings["statsgui-adjust-for-fps-ups"].value,
    layout = mod_settings["statsgui-layout"].value,
    lock_position = mod_settings["statsgui-lock-position"].value,
    position = mod_settings["statsgui-position"].value,
    show_dashboard = mod_settings["statsgui-show-dashboard"].value,
    show_group_headers = mod_settings["statsgui-show-group-headers"].value,
    -- Whether a visible group needs an electric network
    electric_network = false,
    groups = {},
    layouts = {},
  }

  for _, group in pairs(groups) do
    local shown = mod_settings["statsgui-show-group-" .. group.name].value
    settings.groups[group.name] = shown
    local layout = mod_settings["statsgui-layout-" .. group.name].value
    settings.layouts[group.name] = layout == "default" and settings.layout or layout
    if shown and group.electric_network then
      settings.electric_network = true
    end
    for _, stat in pairs(group.stats) do
      settings["show_" .. stat.name] = mod_settings["statsgui-show-sensor-" .. stat.name].value
    end
  end

  player_table.settings = settings
end

return player_data
