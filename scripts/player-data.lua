local player_data = {}

local constants = require("constants")

local stats_gui = require("scripts.stats-gui")

function player_data.init(player_index)
  storage.players[player_index] = {
    settings = {},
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

function player_data.update_settings(player, player_table)
  local mod_settings = player.mod_settings
  local settings = {
    adjust_for_clock = mod_settings["statsgui-adjust-for-clock"].value,
    adjust_for_ups = mod_settings["statsgui-adjust-for-fps-ups"].value,
    layout = mod_settings["statsgui-layout"].value,
    position = mod_settings["statsgui-position"].value,
  }

  for _, sensor_data in pairs(constants.builtin_sensors) do
    local sensor_name = sensor_data.name
    settings["show_" .. sensor_name] = mod_settings["statsgui-show-sensor-" .. sensor_name].value
  end

  player_table.settings = settings
end

function player_data.refresh(player, player_table)
  stats_gui.destroy(player_table)

  player_data.update_settings(player, player_table)

  stats_gui.build(player, player_table)
end

return player_data
