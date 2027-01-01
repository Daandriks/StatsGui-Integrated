local player_data = {}

local groups = require("groups")

function player_data.init(player_index)
  storage.players[player_index] = {
    settings = {},
    networks = {},
    has_group_settings = true,
  }
end

--- Carries the "single line" setting of the original mod over to the layout setting.
--- Only for existing saves: changes made by a mod are not stored outside of the save, so doing this in new games would
--- override the chosen layout every time.
function player_data.migrate_single_line(player)
  local mod_settings = player.mod_settings
  if not mod_settings["statsgui-single-line"].value then
    mod_settings["statsgui-single-line"] = { value = true }
    for _, group in pairs(groups) do
      mod_settings["statsgui-panel-layout-" .. group.name] = { value = "vertical" }
    end
  end
end

--- Carries the position and the default layout of 1.2.0, which were for all groups, over to every group.
--- Only for existing saves, for the same reason as above.
--- Every change raises an event while the other settings are still the old ones, see `is_migrating`.
function player_data.migrate_group_settings(player, player_table)
  if player_table.has_group_settings then
    return
  end
  player_table.is_migrating = true
  local mod_settings = player.mod_settings
  local position = mod_settings["statsgui-position"].value == "left" and "left-side" or "top-right"
  for _, group in pairs(groups) do
    local layout = mod_settings["statsgui-layout-" .. group.name].value
    if layout == "default" then
      layout = mod_settings["statsgui-layout"].value
    end
    mod_settings["statsgui-panel-position-" .. group.name] = { value = position }
    mod_settings["statsgui-panel-layout-" .. group.name] = { value = layout }
  end
  player_table.is_migrating = nil
  player_table.has_group_settings = true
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
    hide_on_hover = mod_settings["statsgui-hide-panels-on-entity-hover"].value,
    lock_position = mod_settings["statsgui-lock-position"].value,
    show_dashboard = mod_settings["statsgui-show-dashboard"].value,
    show_group_headers = mod_settings["statsgui-show-group-headers"].value,
    -- Whether a visible group needs an electric network
    electric_network = false,
    groups = {},
    layouts = {},
    positions = {},
  }

  for _, group in pairs(groups) do
    local shown = mod_settings["statsgui-show-group-" .. group.name].value
    settings.groups[group.name] = shown
    settings.layouts[group.name] = mod_settings["statsgui-panel-layout-" .. group.name].value
    settings.positions[group.name] = mod_settings["statsgui-panel-position-" .. group.name].value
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
